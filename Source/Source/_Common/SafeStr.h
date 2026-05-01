#pragma once
//-----------------------------------------------------------------------------
// SafeStr.h  ?  Buffer-safe string formatting helpers (DT-002 / DT-003)
// Included via DefineCommon.h, available to all server/client modules.
// Note: _snprintf_s is available through StdAfx.h includes in each module.
//-----------------------------------------------------------------------------

//-----------------------------------------------------------------------------
// SAFE_SPRINTF(buf, fmt, ...)
//   Drop-in replacement for sprintf() on local array buffers.
//   Uses sizeof(buf) automatically; always NUL-terminates; truncates silently.
//   Must NOT be used on pointer arguments (sizeof would give pointer size).
//-----------------------------------------------------------------------------
#ifndef SAFE_SPRINTF
#define SAFE_SPRINTF( buf, fmt, ... ) \
    _snprintf_s( (buf), sizeof(buf), _TRUNCATE, (fmt), ##__VA_ARGS__ )
#endif

//-----------------------------------------------------------------------------
// SAFE_SPRINTF_N(buf, n, fmt, ...)
//   Variant for buffers passed as pointer + explicit size.
//-----------------------------------------------------------------------------
#ifndef SAFE_SPRINTF_N
#define SAFE_SPRINTF_N( buf, n, fmt, ... ) \
    _snprintf_s( (buf), (n), _TRUNCATE, (fmt), ##__VA_ARGS__ )
#endif

//-----------------------------------------------------------------------------
// VALIDATE_PACKET_SIZE(received, minimum)
//   Rejects packets that are smaller than the minimum expected size.
//   Returns (void) from the calling function on failure.
//   Use at the top of every network message handler.
//-----------------------------------------------------------------------------
#ifndef VALIDATE_PACKET_SIZE
#define VALIDATE_PACKET_SIZE( received, minimum )                           \
    do {                                                                    \
        if ( static_cast<DWORD>(received) < static_cast<DWORD>(minimum) ) { \
            TRACE( "PACKET_SIZE_INVALID: got=%u need>=%u [%s:%d]\n",        \
                   static_cast<DWORD>(received),                            \
                   static_cast<DWORD>(minimum),                             \
                   __FILE__, __LINE__ );                                    \
            return;                                                         \
        }                                                                   \
    } while(0)
#endif

//-----------------------------------------------------------------------------
// VALIDATE_PACKET_SIZE_RET(received, minimum, retval)
//   Same as VALIDATE_PACKET_SIZE but returns retval (for non-void functions).
//-----------------------------------------------------------------------------
#ifndef VALIDATE_PACKET_SIZE_RET
#define VALIDATE_PACKET_SIZE_RET( received, minimum, retval )               \
    do {                                                                    \
        if ( static_cast<DWORD>(received) < static_cast<DWORD>(minimum) ) { \
            TRACE( "PACKET_SIZE_INVALID: got=%u need>=%u [%s:%d]\n",        \
                   static_cast<DWORD>(received),                            \
                   static_cast<DWORD>(minimum),                             \
                   __FILE__, __LINE__ );                                    \
            return (retval);                                                \
        }                                                                   \
    } while(0)
#endif
