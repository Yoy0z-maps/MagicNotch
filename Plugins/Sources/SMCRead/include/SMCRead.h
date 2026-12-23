#ifndef SMCREAD_H
#define SMCREAD_H
#include <stdbool.h>

/// SMC 키 하나를 숫자로 읽는다 (읽기 전용: 키 정보 읽기와 값 읽기만 하고, 쓰기는 하지 않는다).
/// 지원 형식: "flt "(float), "sp78"(부호 있는 고정소수점), "ui8 ", "ui16", "ui32".
/// 키가 없거나 읽지 못하면 false.
bool mn_smc_read_number(const char *key, double *value);

#endif
