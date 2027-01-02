/* Wird jeder Doom-Datei vorangestellt: FixedMul ohne Funktionsaufruf. GPL 2. */
#include <stdint.h>
#include "m_fixed.h"
#define FixedMul(a, b) ((fixed_t)((int64_t)(fixed_t)(a) * (fixed_t)(b) >> 16))
