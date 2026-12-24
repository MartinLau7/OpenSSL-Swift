#include "pal_crypto.h"

void cc_OPENSSL_free(void *ptr) {
    OPENSSL_free(ptr);
}
