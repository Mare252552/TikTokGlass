// Synthetic UIKit fixtures verify library behavior, NOT TikTok's actual hierarchy.
#import <UIKit/UIKit.h>
#import "TGCompatibility.h"
#import "TGGlass.h"
#import "TGSettings.h"
#import "TGFloatingBar.h"
#import "TGReferenceMotion.h"
@interface TGFloatingBar (ReferenceTests)
- (BOOL)activate:(NSUInteger)index;
- (void)beginTrackingAt:(CGPoint)point;
- (void)trackAt:(CGPoint)point;
- (void)endTrackingAt:(CGPoint)point cancelled:(BOOL)cancelled;
@property(nonatomic,readonly) UIView *surface;
@property(nonatomic,readonly) UIView *rail;
@property(nonatomic,readonly) UIVisualEffectView *lens;
@end
#import <stdlib.h>
@interface TTKTabBar : UIView
@property(nonatomic,strong) id testButtons;
- (id)buttons;
@end
@implementation TTKTabBar
- (id)buttons {return self.testButtons;}
@end
static void Check(BOOL condition,NSString *message) {if(!condition) [NSException raise:@"TestFailure" format:@"%@",message];}
@interface TGSmokeDelegate : UIResponder <UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@property(nonatomic) NSUInteger forwardedActions;
@end
@implementation TGSmokeDelegate
- (void)fixtureAction:(UIControl *)sender {self.forwardedActions++;}
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window=[[UIWindow alloc] initWithFrame:CGRectMake(0,0,393,852)];
    self.window.rootViewController=[UIViewController new];[self.window makeKeyAndVisible];
    dispatch_async(dispatch_get_main_queue(),^{[self runTests];});return YES;
}
- (void)runTests {
    NSMutableArray *passed=[NSMutableArray new];NSString *failure=nil;
    @try {
        Check(TGHasGlassAPI(),@"native iOS 26 glass APIs available");[passed addObject:@"native API availability"];
        TTKTabBar *tab=[[TTKTabBar alloc] initWithFrame:CGRectMake(0,0,350,64)];
        UIButton *first=[UIButton buttonWithType:UIButtonTypeSystem],*second=[UIButton buttonWithType:UIButtonTypeSystem];
        first.frame=CGRectMake(0,0,160,60);second.frame=CGRectMake(175,0,160,60);[tab addSubview:first];[tab addSubview:second];
        tab.testButtons=@42;Check(TGTabButtons(tab)==nil,@"reject nonarray accessor value");
        tab.testButtons=@[first,[UIView new]];Check(TGTabButtons(tab)==nil,@"reject foreign hierarchy");
        tab.testButtons=@[first,second];Check(TGTabButtons(tab).count==2,@"accept valid descendant controls");[passed addObject:@"tab accessor/hierarchy guards"];
        UIButton *button=[UIButton buttonWithType:UIButtonTypeSystem];button.frame=CGRectMake(0,0,80,44);button.backgroundColor=UIColor.redColor;button.accessibilityLabel=@"Search";
        [self.window.rootViewController.view addSubview:button];
        Check([TGCategory(button) isEqualToString:@"search"],@"semantic search match");
        UITextField *field=[[UITextField alloc] initWithFrame:CGRectMake(0,0,180,44)];[field addSubview:button];
        Check(TGCategory(button)==nil,@"exclude text-entry hierarchy");[button removeFromSuperview];[self.window.rootViewController.view addSubview:button];
        [passed addObject:@"semantic discovery and input exclusion"];
        TGGlass *glass=TGGlass.shared;[glass beginPass];[glass applyToView:button category:@"search"];[glass endPass];
        NSUInteger count=button.subviews.count;[glass beginPass];[glass applyToView:button category:@"search"];[glass endPass];
        Check(count==button.subviews.count,@"repeated discovery must not duplicate overlays");
        UIVisualEffectView *effect=nil;for(UIView *v in button.subviews) if([v isKindOfClass:UIVisualEffectView.class]) effect=(id)v;
        Check([effect.effect isKindOfClass:UIGlassEffect.class],@"actual glass effect object, not blur");
        Check(!effect.userInteractionEnabled,@"decorative plate preserves hit testing");
        [glass restoreAll];Check(effect.superview==nil,@"overlay removed");Check([button.backgroundColor isEqual:UIColor.redColor],@"original background restored");
        [passed addObject:@"real glass, idempotence, touch and background restoration"];
        [glass beginPass];[glass applyToTabBar:tab buttons:@[first,second]];[glass endPass];
        UIView *rail=nil;UIVisualEffectView *active=nil;NSUInteger effectCount=0;
        UIView *surface=nil;for(UIView *v in tab.subviews)if([v.accessibilityIdentifier isEqualToString:@"TikTokGlass.DockSurface"])surface=v;
        for(UIView *v in surface.subviews){if([v.accessibilityIdentifier isEqualToString:@"TikTokGlass.ReferenceDock"])rail=v;if([v isKindOfClass:UIVisualEffectView.class]){active=(id)v;effectCount++;}}
        Check(rail && ![rail isKindOfClass:UIVisualEffectView.class] && effectCount==1,@"plain rail and exactly one effect view");
        Check([active.effect isKindOfClass:UIGlassEffect.class] && !active.userInteractionEnabled && surface.subviews.lastObject==active,@"single native glass lens refracts icon artwork without intercepting taps");
        Check(first.superview==tab && second.superview==tab,@"host navigation controls not reparented");[glass restoreAll];[passed addObject:@"native container and original tab ownership"];
        TTKTabBar *nativeHost=[[TTKTabBar alloc] initWithFrame:CGRectMake(0,700,393,80)];
        NSMutableArray *five=[NSMutableArray new];
        for(NSUInteger i=0;i<5;i++) {UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];[b setImage:[UIImage systemImageNamed:@"house"] forState:UIControlStateNormal];[b setTitle:@"Fixture" forState:UIControlStateNormal];b.frame=CGRectMake(i*70,0,70,60);[b addTarget:self action:@selector(fixtureAction:) forControlEvents:UIControlEventTouchUpInside];[nativeHost addSubview:b];[five addObject:b];}
        nativeHost.testButtons=five;[self.window.rootViewController.view addSubview:nativeHost];CGRect savedFrame=nativeHost.frame;
        TGFloatingBar *adapter=[[TGFloatingBar alloc] initWithHost:nativeHost buttons:five];[adapter update];
        Check(TGTabButtons(nativeHost).count==5,@"all five original controls remain discoverable");
        Check(fabs(nativeHost.frame.origin.x-18)<1 && fabs(nativeHost.frame.size.height-62)<1,@"floating bar insets and height");
        for(NSUInteger i=0;i<5;i++) Check([adapter activate:i],@"original action available");
        Check(self.forwardedActions==5,@"all five original actions forwarded exactly once");
        UIView *wrapper=[UIView new];UIButton *nested=[UIButton buttonWithType:UIButtonTypeSystem];
        [nested addTarget:self action:@selector(fixtureAction:) forControlEvents:UIControlEventTouchUpInside];[wrapper addSubview:nested];
        UIView *secondWrapper=[UIView new];TGFloatingBar *nestedAdapter=[[TGFloatingBar alloc] initWithHost:[UIView new] buttons:@[wrapper,secondWrapper]];
        Check([nestedAdapter activate:0] && self.forwardedActions==6,@"nested public control activates during slide navigation");[nestedAdapter restore];self.forwardedActions=5;
        [adapter beginTrackingAt:CGPointMake(5,31)];[adapter trackAt:CGPointMake(250,80)];[adapter endTrackingAt:CGPointMake(250,80) cancelled:YES];Check(self.forwardedActions==5,@"cancelled drag must not activate a tab");
        [adapter beginTrackingAt:CGPointMake(20,31)];[adapter trackAt:CGPointMake(20,-500)];
        Check(adapter.rail.frame.origin.y < -100 && adapter.lens.bounds.size.height>40,@"upward drag can extend beyond the dock and grow the capsule");
        [adapter endTrackingAt:CGPointMake(20,-500) cancelled:YES];
        nativeHost.frame=CGRectMake(0,700,393,80);[nativeHost setNeedsLayout];[nativeHost layoutIfNeeded];Check(fabs(nativeHost.frame.origin.x-18)<1,@"dock persists after host relayout");
        Check(fabs(TGRubber(48,6,48)-3)<.01 && TGNearest(999,350,5)==4,@"reference rubber resistance and nearest-item clamp");
        [adapter restore];Check(CGRectEqualToRect(nativeHost.frame,savedFrame),@"original host geometry restored");
        for(UIView *b in five) Check(b.alpha==1 && !b.hidden,@"original visibility restored");
        [nativeHost removeFromSuperview];[passed addObject:@"reference drag, cancellation, all five actions, host relayout and restoration"];
        UIViewController *modal=[UIViewController new];[self.window.rootViewController presentViewController:modal animated:NO completion:nil];
        Check(TGProtectedScreenVisible(self.window),@"modal login and search routes suspend dock customization");
        [self.window.rootViewController dismissViewControllerAnimated:NO completion:nil];[passed addObject:@"login and search modal isolation"];
        UIButton *counter=[UIButton buttonWithType:UIButtonTypeSystem];counter.frame=CGRectMake(0,0,52,96);[counter setImage:[UIImage systemImageNamed:@"heart"] forState:UIControlStateNormal];[counter setTitle:@"1234567" forState:UIControlStateNormal];[counter layoutIfNeeded];
        [glass beginPass];[glass applyToView:counter category:@"videoControls"];[glass endPass];
        UIVisualEffectView *small=nil;for(UIView *v in counter.subviews) if([v isKindOfClass:UIVisualEffectView.class]) small=(id)v;
        Check(small.bounds.size.height<60,@"counter must not enlarge glass plate");[glass restoreAll];[passed addObject:@"icon-sized video plate independent of counter"];
        UINavigationBar *nav=[[UINavigationBar alloc] initWithFrame:CGRectMake(0,0,350,64)];
        UINavigationBarAppearance *original=[nav.standardAppearance copy];original.backgroundColor=UIColor.greenColor;nav.standardAppearance=original;
        [glass beginPass];[glass applyToNativeBar:nav];[glass endPass];[glass restoreAll];
        Check([nav.standardAppearance.backgroundColor isEqual:UIColor.greenColor],@"native appearance restored");[passed addObject:@"navigation appearance restoration"];
        TGSettings.shared.intensity=2;Check(TGSettings.shared.intensity==1,@"clamp upper intensity");TGSettings.shared.intensity=-1;Check(TGSettings.shared.intensity==0,@"clamp lower intensity");
        [TGSettings.shared setEnabled:NO key:@"enabled"];
        NSUserDefaults *fresh=[[NSUserDefaults alloc] initWithSuiteName:@"dev.tiktokglass.preferences"];
        Check([fresh objectForKey:@"enabled"]!=nil && ![fresh boolForKey:@"enabled"],@"preferences retained in same suite");
        [TGSettings.shared setEnabled:YES key:@"enabled"];TGSettings.shared.intensity=0.5;[passed addObject:@"preferences storage and intensity bounds"];
    } @catch(NSException *e) {failure=[NSString stringWithFormat:@"%@: %@",e.name,e.reason];}
    NSDictionary *report=@{@"passed":passed,@"failure":failure ?: NSNull.null,@"scope":@"Synthetic UIKit library tests; no TikTok or physical device tested"};
    NSData *data=[NSJSONSerialization dataWithJSONObject:report options:NSJSONWritingPrettyPrinted error:nil];
    NSString *path=[NSHomeDirectory() stringByAppendingPathComponent:@"Documents/smoke-results.json"];
    [data writeToFile:path atomically:YES];NSLog(@"TikTokGlass smoke report: %@",report);exit(failure?1:0);
}
@end
int main(int argc,char **argv) {@autoreleasepool {return UIApplicationMain(argc,argv,nil,NSStringFromClass(TGSmokeDelegate.class));}}
