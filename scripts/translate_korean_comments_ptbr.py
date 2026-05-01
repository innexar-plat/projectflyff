#!/usr/bin/env python3
"""
Translate Korean comments in source files to Brazilian Portuguese.

Features:
- Scans C/C++ style comments (// and /* */) while ignoring strings/chars.
- Detects Korean text (Hangul blocks) and translates only comment bodies.
- Supports OpenAI-compatible chat completion API.
- Handles common encodings used in legacy Flyff sources (utf-8, cp949/euc-kr).
- Has dry-run mode and persistent translation cache.

Usage examples:
  python scripts/translate_korean_comments_ptbr.py --root Source/Source --dry-run
  python scripts/translate_korean_comments_ptbr.py --root Source/Source --write

Environment:
  OPENAI_API_KEY=your_key
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, List, Optional, Tuple
from urllib import error as urlerror
from urllib import request as urlrequest


DEFAULT_EXTENSIONS = {".c", ".cc", ".cpp", ".cxx", ".h", ".hpp", ".inl", ".cs"}
HANGUL_RE = re.compile(r"[\u1100-\u11FF\u3130-\u318F\uAC00-\uD7A3]")


@dataclass
class CommentSpan:
    start: int
    end: int
    kind: str  # 'line' or 'block'
    marker_len: int


@dataclass
class FileResult:
    path: Path
    changed: bool
    translated_count: int
    encoding: str
    error: Optional[str] = None


class TranslationError(Exception):
    pass


class OpenAITranslator:
    def __init__(self, api_key: str, model: str, base_url: str, timeout: int = 45):
        if not api_key:
            raise TranslationError("OPENAI_API_KEY is missing.")
        self.api_key = api_key
        self.model = model
        self.base_url = base_url.rstrip("/")
        self.timeout = timeout

    def translate(self, text: str) -> str:
        payload = {
            "model": self.model,
            "temperature": 0,
            "messages": [
                {
                    "role": "system",
                    "content": (
                        "Translate Korean developer comments into Brazilian Portuguese. "
                        "Preserve identifiers, numbers, punctuation, and technical terms when needed. "
                        "Return only the translated text."
                    ),
                },
                {"role": "user", "content": text},
            ],
        }

        data = json.dumps(payload).encode("utf-8")
        req = urlrequest.Request(
            f"{self.base_url}/chat/completions",
            data=data,
            headers={
                "Authorization": f"Bearer {self.api_key}",
                "Content-Type": "application/json",
            },
            method="POST",
        )

        try:
            with urlrequest.urlopen(req, timeout=self.timeout) as resp:
                body = resp.read().decode("utf-8", errors="replace")
        except urlerror.HTTPError as exc:
            detail = exc.read().decode("utf-8", errors="replace")
            raise TranslationError(f"HTTP error {exc.code}: {detail}") from exc
        except urlerror.URLError as exc:
            raise TranslationError(f"Network error: {exc}") from exc

        try:
            parsed = json.loads(body)
            content = parsed["choices"][0]["message"]["content"]
            if not isinstance(content, str) or not content.strip():
                raise KeyError("empty content")
            return content.strip()
        except Exception as exc:
            raise TranslationError(f"Invalid API response: {body[:500]}") from exc


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Translate Korean comments to pt-BR.")
    parser.add_argument("--root", default=".", help="Root folder to scan.")
    parser.add_argument(
        "--extensions",
        default=",".join(sorted(DEFAULT_EXTENSIONS)),
        help="Comma-separated file extensions to include.",
    )
    parser.add_argument(
        "--exclude",
        default=".git,Output,Resource,Client,Database,node_modules",
        help="Comma-separated folder names to skip.",
    )
    parser.add_argument("--write", action="store_true", help="Write changes in-place.")
    parser.add_argument("--dry-run", action="store_true", help="Preview without writing files.")
    parser.add_argument(
        "--model",
        default="gpt-4o-mini",
        help="Model for OpenAI-compatible API.",
    )
    parser.add_argument(
        "--base-url",
        default="https://api.openai.com/v1",
        help="OpenAI-compatible base URL.",
    )
    parser.add_argument(
        "--cache-file",
        default=".korean_comment_translation_cache.json",
        help="Cache file path.",
    )
    parser.add_argument(
        "--max-files",
        type=int,
        default=0,
        help="Optional scan cap for testing. 0 means no limit.",
    )
    parser.add_argument(
        "--sleep-ms",
        type=int,
        default=0,
        help="Optional delay between API requests in milliseconds.",
    )
    return parser.parse_args()


def detect_encoding_and_read(path: Path) -> Tuple[str, str]:
    raw = path.read_bytes()
    for enc in ("utf-8", "utf-8-sig", "cp949", "euc-kr"):
        try:
            return raw.decode(enc), enc
        except UnicodeDecodeError:
            continue
    # Last resort to avoid hard failure; preserves content round-trip reasonably.
    return raw.decode("latin-1"), "latin-1"


def write_with_encoding(path: Path, content: str, encoding: str) -> None:
    path.write_text(content, encoding=encoding, newline="")


def has_korean(text: str) -> bool:
    return bool(HANGUL_RE.search(text))


def leading_trailing_ws(text: str) -> Tuple[str, str, str]:
    if not text:
        return "", "", ""
    left_len = len(text) - len(text.lstrip())
    right_len = len(text) - len(text.rstrip())
    left = text[:left_len]
    right = text[len(text) - right_len :] if right_len else ""
    core = text[left_len : len(text) - right_len if right_len else len(text)]
    return left, core, right


def is_escaped(text: str, idx: int) -> bool:
    backslashes = 0
    i = idx - 1
    while i >= 0 and text[i] == "\\":
        backslashes += 1
        i -= 1
    return (backslashes % 2) == 1


def find_comment_spans(text: str) -> List[CommentSpan]:
    spans: List[CommentSpan] = []
    i = 0
    n = len(text)
    in_string = False
    string_char = ""

    while i < n:
        ch = text[i]
        nxt = text[i + 1] if i + 1 < n else ""

        if in_string:
            if ch == string_char and not is_escaped(text, i):
                in_string = False
            i += 1
            continue

        if ch in ('"', "'"):
            in_string = True
            string_char = ch
            i += 1
            continue

        if ch == "/" and nxt == "/":
            start = i
            i += 2
            while i < n and text[i] != "\n":
                i += 1
            spans.append(CommentSpan(start=start, end=i, kind="line", marker_len=2))
            continue

        if ch == "/" and nxt == "*":
            start = i
            i += 2
            while i + 1 < n and not (text[i] == "*" and text[i + 1] == "/"):
                i += 1
            i = min(i + 2, n)
            spans.append(CommentSpan(start=start, end=i, kind="block", marker_len=2))
            continue

        i += 1

    return spans


def load_cache(path: Path) -> Dict[str, str]:
    if not path.exists():
        return {}
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except Exception:
        return {}


def save_cache(path: Path, cache: Dict[str, str]) -> None:
    path.write_text(json.dumps(cache, ensure_ascii=False, indent=2), encoding="utf-8")


def translate_comment_body(
    body: str,
    translator: OpenAITranslator,
    cache: Dict[str, str],
    sleep_ms: int,
) -> Tuple[str, bool]:
    if not has_korean(body):
        return body, False

    left, core, right = leading_trailing_ws(body)
    if not core.strip() or not has_korean(core):
        return body, False

    key = core
    if key in cache:
        translated = cache[key]
    else:
        translated = translator.translate(core)
        cache[key] = translated
        if sleep_ms > 0:
            time.sleep(sleep_ms / 1000.0)

    return f"{left}{translated}{right}", True


def replace_comment_text(
    text: str,
    spans: List[CommentSpan],
    translator: OpenAITranslator,
    cache: Dict[str, str],
    sleep_ms: int,
) -> Tuple[str, int]:
    translated_count = 0
    out_parts: List[str] = []
    last = 0

    for span in spans:
        out_parts.append(text[last:span.start])
        fragment = text[span.start:span.end]

        if span.kind == "line":
            # Keep leading code and marker as-is, translate only body after //
            marker_pos = fragment.find("//")
            if marker_pos >= 0:
                prefix = fragment[: marker_pos + 2]
                body = fragment[marker_pos + 2 :]
                new_body, changed = translate_comment_body(body, translator, cache, sleep_ms)
                if changed:
                    translated_count += 1
                out_parts.append(prefix + new_body)
            else:
                out_parts.append(fragment)

        elif span.kind == "block":
            if fragment.startswith("/*") and fragment.endswith("*/"):
                body = fragment[2:-2]
                new_body, changed = translate_comment_body(body, translator, cache, sleep_ms)
                if changed:
                    translated_count += 1
                out_parts.append("/*" + new_body + "*/")
            else:
                out_parts.append(fragment)

        else:
            out_parts.append(fragment)

        last = span.end

    out_parts.append(text[last:])
    return "".join(out_parts), translated_count


def should_skip_path(path: Path, excludes: set[str]) -> bool:
    return any(part in excludes for part in path.parts)


def iter_source_files(root: Path, extensions: set[str], excludes: set[str], max_files: int) -> List[Path]:
    result: List[Path] = []
    for p in root.rglob("*"):
        if not p.is_file():
            continue
        if should_skip_path(p, excludes):
            continue
        if p.suffix.lower() not in extensions:
            continue
        result.append(p)
        if max_files > 0 and len(result) >= max_files:
            break
    return result


def process_file(
    path: Path,
    translator: OpenAITranslator,
    cache: Dict[str, str],
    write_changes: bool,
    sleep_ms: int,
) -> FileResult:
    try:
        content, encoding = detect_encoding_and_read(path)
    except Exception as exc:
        return FileResult(path=path, changed=False, translated_count=0, encoding="?", error=str(exc))

    spans = find_comment_spans(content)
    if not spans:
        return FileResult(path=path, changed=False, translated_count=0, encoding=encoding)

    try:
        updated, translated_count = replace_comment_text(content, spans, translator, cache, sleep_ms)
    except Exception as exc:
        return FileResult(path=path, changed=False, translated_count=0, encoding=encoding, error=str(exc))

    changed = updated != content
    if changed and write_changes:
        try:
            write_with_encoding(path, updated, encoding)
        except Exception as exc:
            return FileResult(path=path, changed=False, translated_count=0, encoding=encoding, error=str(exc))

    return FileResult(path=path, changed=changed, translated_count=translated_count, encoding=encoding)


def main() -> int:
    args = parse_args()

    root = Path(args.root).resolve()
    if not root.exists():
        print(f"[error] Root folder does not exist: {root}")
        return 2

    extensions = {ext.strip().lower() for ext in args.extensions.split(",") if ext.strip()}
    excludes = {e.strip() for e in args.exclude.split(",") if e.strip()}

    api_key = os.getenv("OPENAI_API_KEY", "")
    try:
        translator = OpenAITranslator(api_key=api_key, model=args.model, base_url=args.base_url)
    except TranslationError as exc:
        print(f"[error] Translator setup failed: {exc}")
        print("Set OPENAI_API_KEY before running.")
        return 2

    cache_path = Path(args.cache_file)
    if not cache_path.is_absolute():
        cache_path = root / cache_path
    cache = load_cache(cache_path)

    files = iter_source_files(root, extensions, excludes, args.max_files)
    if not files:
        print("[info] No matching files found.")
        return 0

    print(f"[info] Scanning {len(files)} files under: {root}")
    print(f"[info] Mode: {'WRITE' if args.write else 'DRY-RUN'}")

    changed_files = 0
    translated_comments = 0
    errors = 0

    for idx, path in enumerate(files, 1):
        result = process_file(path, translator, cache, write_changes=args.write, sleep_ms=args.sleep_ms)

        if result.error:
            errors += 1
            print(f"[error] {path}: {result.error}")
            continue

        if result.changed:
            changed_files += 1
            translated_comments += result.translated_count
            print(
                f"[ok] {idx}/{len(files)} {path} | encoding={result.encoding} | "
                f"translated_comments={result.translated_count}"
            )

    save_cache(cache_path, cache)

    print("\n[summary]")
    print(f"changed_files={changed_files}")
    print(f"translated_comments={translated_comments}")
    print(f"errors={errors}")
    print(f"cache={cache_path}")

    if not args.write:
        print("[info] Dry-run complete. Re-run with --write to apply changes.")

    return 1 if errors > 0 else 0


if __name__ == "__main__":
    sys.exit(main())
