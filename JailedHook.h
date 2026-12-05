#ifndef FR33D0M_JAILED_HOOK_H
#define FR33D0M_JAILED_HOOK_H

#import <objc/runtime.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

struct fr33d0m_rebinding {
    const char *name;
    void *replacement;
    void **replaced;
};

#ifdef FR33D0M_JAILED
void MSHookMessageEx(Class _class, SEL message, IMP hook, IMP *old);
#endif
int fr33d0m_rebind_symbols(struct fr33d0m_rebinding rebindings[], size_t rebindings_nel);

#ifdef __cplusplus
}
#endif

#endif
