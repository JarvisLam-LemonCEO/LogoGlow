#import <Foundation/Foundation.h>
#include <stdbool.h>
NS_ASSUME_NONNULL_BEGIN
NSObject * _Nullable LGCreateClient(Class cls);
NS_ASSUME_NONNULL_END
// Optional system-wide Option-Command-L. No accessibility or keyboard monitoring.
bool LGInstallHotKey(unsigned int keyCode, void (* _Nonnull callback)(void));
void LGRemoveHotKey(void);
// Emergency cleanup only, after the lid guard has exited abnormally.
bool LGRestoreClamshellSleep(void);
