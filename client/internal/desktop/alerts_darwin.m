#import <UserNotifications/UserNotifications.h>
#include "_cgo_export.h"

@interface AirimAlerts : NSObject <UNUserNotificationCenterDelegate>
@end
@implementation AirimAlerts
- (void)userNotificationCenter:(UNUserNotificationCenter *)center
  willPresentNotification:(UNNotification *)notification
  withCompletionHandler:(void (^)(UNNotificationPresentationOptions))done {
  done(UNNotificationPresentationOptionSound | UNNotificationPresentationOptionAlert);
}
- (void)userNotificationCenter:(UNUserNotificationCenter *)center
  didReceiveNotificationResponse:(UNNotificationResponse *)response
  withCompletionHandler:(void (^)(void))done {
  NSString *action = response.actionIdentifier;
  int command = [action isEqualToString:@"answer"] ? 3 :
                [action isEqualToString:@"reject"] ? 4 : 5;
  airimAction(command, (char *)response.notification.request.identifier.UTF8String);
  done();
}
@end
static AirimAlerts *delegate;
void setupAlerts(void) {
  @autoreleasepool {
    delegate = [AirimAlerts new];
    UNUserNotificationCenter *center = UNUserNotificationCenter.currentNotificationCenter;
    center.delegate = delegate;
    UNNotificationAction *answer = [UNNotificationAction actionWithIdentifier:@"answer" title:@"接听" options:UNNotificationActionOptionAuthenticationRequired];
    UNNotificationAction *reject = [UNNotificationAction actionWithIdentifier:@"reject" title:@"拒绝" options:UNNotificationActionOptionAuthenticationRequired];
    UNNotificationCategory *calls = [UNNotificationCategory categoryWithIdentifier:@"incoming" actions:@[answer,reject] intentIdentifiers:@[] options:0];
    [center setNotificationCategories:[NSSet setWithObject:calls]];
  }
}
int postAlert(const char *key,const char *title,int call) {
  @autoreleasepool {
    UNUserNotificationCenter *center = UNUserNotificationCenter.currentNotificationCenter;
    UNMutableNotificationContent *c = [UNMutableNotificationContent new];
    c.title = @"AirIM";
    c.body = [NSString stringWithUTF8String:title];
    if (call) c.categoryIdentifier = @"incoming";
    c.sound = UNNotificationSound.defaultSound;
    NSString *ref = [NSString stringWithUTF8String:key];
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    __block BOOL accepted = NO;
    [center getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *s) {
      if (s.authorizationStatus != UNAuthorizationStatusAuthorized || s.alertSetting != UNNotificationSettingEnabled) {
        dispatch_semaphore_signal(done);
        return;
      }
      [center addNotificationRequest:[UNNotificationRequest requestWithIdentifier:ref content:c trigger:nil] withCompletionHandler:^(NSError *e) {
        accepted = e == nil;
        dispatch_semaphore_signal(done);
      }];
    }];
    BOOL ok = !dispatch_semaphore_wait(done,dispatch_time(DISPATCH_TIME_NOW,2*NSEC_PER_SEC)) && accepted;
    [c release];
    dispatch_release(done);
    return ok;
  }
}
void dismissAlert(const char *key) {
  @autoreleasepool {
    NSArray *ids = @[[NSString stringWithUTF8String:key]];
    [UNUserNotificationCenter.currentNotificationCenter removePendingNotificationRequestsWithIdentifiers:ids];
    [UNUserNotificationCenter.currentNotificationCenter removeDeliveredNotificationsWithIdentifiers:ids];
  }
}
