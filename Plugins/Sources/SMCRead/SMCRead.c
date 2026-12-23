// 읽기 전용 SMC 접근. 배터리 온도(TB0T 등)를 읽는 데만 쓴다.
// AppleSMC 사용자 클라이언트의 구조체 메서드 2번에 "키 정보"(9)와 "읽기"(5) 명령만 보낸다. 쓰기(6)는 보내지 않는다.
#include "SMCRead.h"
#include <IOKit/IOKitLib.h>
#include <pthread.h>
#include <string.h>

typedef struct { char major, minor, build, reserved; UInt16 release; } MNSMCVersion;
typedef struct { UInt16 version, length; UInt32 cpu, gpu, mem; } MNSMCPowerLimit;
typedef struct { UInt32 dataSize; UInt32 dataType; char dataAttributes; } MNSMCKeyInfo;
typedef struct {
    UInt32 key;
    MNSMCVersion version;
    MNSMCPowerLimit powerLimit;
    MNSMCKeyInfo keyInfo;
    char result, status, command;
    UInt32 data32;
    unsigned char bytes[32];
} MNSMCParam;

enum { kCommandReadKeyInfo = 9, kCommandReadBytes = 5, kSelector = 2 };

static io_connect_t connection = 0;
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;

static UInt32 fourcc(const char *s) {
    return (UInt32)(unsigned char)s[0] << 24 | (UInt32)(unsigned char)s[1] << 16
         | (UInt32)(unsigned char)s[2] << 8 | (UInt32)(unsigned char)s[3];
}

static bool open_connection(void) {
    if (connection) return true;
    io_service_t service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"));
    if (!service) return false;
    kern_return_t result = IOServiceOpen(service, mach_task_self(), 0, &connection);
    IOObjectRelease(service);
    if (result != KERN_SUCCESS) { connection = 0; return false; }
    return true;
}

static bool call(MNSMCParam *input, MNSMCParam *output) {
    size_t size = sizeof(MNSMCParam);
    return IOConnectCallStructMethod(connection, kSelector, input, sizeof(MNSMCParam), output, &size) == KERN_SUCCESS
        && output->result == 0;
}

bool mn_smc_read_number(const char *key, double *value) {
    if (!key || strlen(key) != 4 || !value) return false;
    pthread_mutex_lock(&lock);
    bool ok = false;
    if (open_connection()) {
        MNSMCParam input, output;
        memset(&input, 0, sizeof input); memset(&output, 0, sizeof output);
        input.key = fourcc(key);
        input.command = kCommandReadKeyInfo;
        if (call(&input, &output)) {
            MNSMCKeyInfo info = output.keyInfo;
            memset(&input, 0, sizeof input); memset(&output, 0, sizeof output);
            input.key = fourcc(key);
            input.keyInfo.dataSize = info.dataSize;
            input.command = kCommandReadBytes;
            if (info.dataSize > 0 && info.dataSize <= 32 && call(&input, &output)) {
                const unsigned char *b = output.bytes;
                if (info.dataType == fourcc("flt ") && info.dataSize == 4) {
                    float f; memcpy(&f, b, 4); *value = f; ok = true;
                } else if (info.dataType == fourcc("sp78") && info.dataSize == 2) {
                    *value = (double)(SInt16)((b[0] << 8) | b[1]) / 256.0; ok = true;
                } else if (info.dataType == fourcc("ui8 ") && info.dataSize == 1) {
                    *value = b[0]; ok = true;
                } else if (info.dataType == fourcc("ui16") && info.dataSize == 2) {
                    *value = (UInt16)((b[0] << 8) | b[1]); ok = true;
                } else if (info.dataType == fourcc("ui32") && info.dataSize == 4) {
                    *value = (UInt32)b[0] << 24 | (UInt32)b[1] << 16 | (UInt32)b[2] << 8 | b[3]; ok = true;
                }
            }
        }
    }
    pthread_mutex_unlock(&lock);
    return ok;
}
