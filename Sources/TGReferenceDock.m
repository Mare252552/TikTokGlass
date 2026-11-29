#import "TGFloatingBar.h"
#import "TGSettings.h"
#import "TGCompatibility.h"
#import "TGReferenceMotion.h"
#import <objc/runtime.h>
@interface TGWeakDock:NSObject
@property(nonatomic,weak) TGFloatingBar *dock;
@end
@implementation TGWeakDock
@end
static char dockKey;
@interface TGFloatingBar () <UIGestureRecognizerDelegate>
@property(nonatomic,weak) UIView *host;
@property(nonatomic,strong) NSArray<UIView *> *buttons;
@property(nonatomic,strong) NSArray *frames,*colors;
@property(nonatomic,strong) NSMutableArray *gestures,*backgrounds;
@property(nonatomic,strong) NSMapTable<UIView *,UIColor *> *backColors;
@property(nonatomic,strong) UIVisualEffectView *container,*body,*lens;
@property(nonatomic,strong) UIColor *background;
@property(nonatomic,strong) UITabBarAppearance *standard,*edge;
@property(nonatomic) CGRect originalFrame;
@property(nonatomic) BOOL clipped,dragging,updating,restored;
@property(nonatomic) NSInteger selected;
@property(nonatomic) CGPoint down;
@property(nonatomic) CGFloat dragOffset;
@end
@implementation TGFloatingBar
- (NSUInteger)count {return !self.buttons.count && [self.host isKindOfClass:UITabBar.class]?((UITabBar *)self.host).items.count:self.buttons.count;}
- (instancetype)initWithHost:(UIView *)host buttons:(NSArray<UIView *> *)buttons {
 if((self=[super init])){
  _host=host;_buttons=[buttons copy];_originalFrame=host.frame;_background=host.backgroundColor;_clipped=host.clipsToBounds;_gestures=[NSMutableArray new];_backgrounds=[NSMutableArray new];_backColors=[NSMapTable weakToStrongObjectsMapTable];
  NSMutableArray *frames=[NSMutableArray new],*colors=[NSMutableArray new];
  for(UIView *b in buttons){[frames addObject:[NSValue valueWithCGRect:b.frame]];[colors addObject:b.backgroundColor?:NSNull.null];if([b isKindOfClass:UIControl.class])[(UIControl *)b addTarget:self action:@selector(tapped:) forControlEvents:UIControlEventTouchUpInside|UIControlEventPrimaryActionTriggered];else{UITapGestureRecognizer *t=[[UITapGestureRecognizer alloc]initWithTarget:self action:@selector(tapped:)];t.cancelsTouchesInView=NO;t.delegate=self;[b addGestureRecognizer:t];[_gestures addObject:t];}}
  _frames=frames;_colors=colors;
  if([host isKindOfClass:UITabBar.class]){UITabBar *bar=(id)host;_standard=[bar.standardAppearance copy];_edge=[bar.scrollEdgeAppearance copy];UITabBarAppearance *a=[bar.standardAppearance copy];a.backgroundEffect=nil;a.backgroundColor=UIColor.clearColor;a.backgroundImage=nil;a.shadowColor=UIColor.clearColor;bar.standardAppearance=a;bar.scrollEdgeAppearance=a;}
  UIGlassContainerEffect *group=[UIGlassContainerEffect new];group.spacing=0;_container=[[UIVisualEffectView alloc]initWithEffect:group];_container.accessibilityIdentifier=@"TikTokGlass.ReferenceDock";_container.userInteractionEnabled=NO;_container.accessibilityElementsHidden=YES;
  _body=[[UIVisualEffectView alloc]initWithEffect:[UIGlassEffect effectWithStyle:UIGlassEffectStyleClear]];UIGlassEffect *e=[UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];e.interactive=YES;_lens=[[UIVisualEffectView alloc]initWithEffect:e];_lens.accessibilityIdentifier=@"TikTokGlass.ActiveGlass";
  [_container.contentView addSubview:_body];[host insertSubview:_container atIndex:0];_lens.userInteractionEnabled=NO;_lens.accessibilityElementsHidden=YES;[host addSubview:_lens];
  UIPanGestureRecognizer *pan=[[UIPanGestureRecognizer alloc]initWithTarget:self action:@selector(panned:)];pan.delegate=self;pan.maximumNumberOfTouches=1;[host addGestureRecognizer:pan];[_gestures addObject:pan];[self observeLayout];[self update];
 }return self;
}
- (void)observeLayout {
 TGWeakDock *box=[TGWeakDock new];box.dock=self;objc_setAssociatedObject(self.host,&dockKey,box,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 static NSMutableSet *classes;if(!classes)classes=[NSMutableSet new];Class cls=self.host.class;NSString *name=NSStringFromClass(cls);if([classes containsObject:name])return;
 Method method=class_getInstanceMethod(cls,@selector(layoutSubviews));if(!method)return;NSMethodSignature *sig=[NSMethodSignature signatureWithObjCTypes:method_getTypeEncoding(method)];if(sig.numberOfArguments!=2 || strcmp(sig.methodReturnType,@encode(void)))return;
 IMP old=method_getImplementation(method);IMP replacement=imp_implementationWithBlock(^(UIView *v){((void(*)(id,SEL))old)(v,@selector(layoutSubviews));TGWeakDock *ref=objc_getAssociatedObject(v,&dockKey);[ref.dock update];});class_replaceMethod(cls,@selector(layoutSubviews),replacement,method_getTypeEncoding(method));[classes addObject:name];
}
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g{return self.count>1 && !UIAccessibilityIsVoiceOverRunning();}
- (BOOL)activate:(NSUInteger)i {
 if(i>=self.count)return NO;
 if(!self.buttons.count && [self.host isKindOfClass:UITabBar.class]){UITabBar *bar=(id)self.host;if(![bar.delegate respondsToSelector:@selector(tabBar:didSelectItem:)])return NO;bar.selectedItem=bar.items[i];[bar.delegate tabBar:bar didSelectItem:bar.items[i]];return YES;}
 UIView *b=self.buttons[i];if(![b isKindOfClass:UIControl.class])return NO;UIControl *c=(id)b;BOOL primary=NO,hasAction=NO;for(id target in c.allTargets)if(target!=self){if([c actionsForTarget:target forControlEvent:UIControlEventPrimaryActionTriggered].count){primary=YES;hasAction=YES;}if([c actionsForTarget:target forControlEvent:UIControlEventTouchUpInside].count)hasAction=YES;}
 if(!hasAction || !c.enabled)return NO;[c sendActionsForControlEvents:primary?UIControlEventPrimaryActionTriggered:UIControlEventTouchUpInside];return YES;
}
- (void)tapped:(id)sender {UIView *b=[sender isKindOfClass:UIGestureRecognizer.class]?[(UIGestureRecognizer *)sender view]:sender;NSUInteger i=[self.buttons indexOfObject:b];if(i!=NSNotFound && !(self.count==5 && i==2)){self.selected=i;[self settle];}}
- (void)panned:(UIPanGestureRecognizer *)pan {CGPoint p=[pan locationInView:self.host];if(pan.state==UIGestureRecognizerStateBegan)[self beginTrackingAt:p];if(pan.state==UIGestureRecognizerStateChanged)[self trackAt:p];if(pan.state==UIGestureRecognizerStateEnded || pan.state==UIGestureRecognizerStateCancelled || pan.state==UIGestureRecognizerStateFailed)[self endTrackingAt:p cancelled:pan.state!=UIGestureRecognizerStateEnded];}
- (void)beginTrackingAt:(CGPoint)p {self.dragging=YES;self.down=p;[self.lens.layer removeAllAnimations];self.dragOffset=fabs(p.x-self.lens.center.x)<self.lens.bounds.size.width/2?p.x-self.lens.center.x:0;[self trackAt:p];}
- (void)trackAt:(CGPoint)p {
 CGFloat w=self.host.bounds.size.width,h=self.host.bounds.size.height,slot=w/MAX(1,self.count),pointer=p.x-self.dragOffset;CGFloat inside=fmax(slot/2,fmin(w-slot/2,pointer)),px=TGRubber(pointer-inside,5.4,48),py=TGRubber(p.y-self.down.y,fmin(6.5,h*.16)*.72,40);CGFloat extra=UIAccessibilityIsReduceMotionEnabled()?0:4;
 self.lens.bounds=CGRectMake(0,0,fmax(h-10,slot-10)+extra*2,h-10+extra*2);self.lens.center=CGPointMake(inside+px,h/2+py);self.lens.layer.cornerRadius=self.lens.bounds.size.height/2;if(!UIAccessibilityIsReduceMotionEnabled())self.body.transform=CGAffineTransformMakeScale(1+fabs(px)/fmax(w,1),1+fabs(py)/fmax(h,1));
}
- (void)endTrackingAt:(CGPoint)p cancelled:(BOOL)cancelled {if(!self.dragging)return;self.dragging=NO;NSUInteger i=TGNearest(p.x-self.dragOffset,self.host.bounds.size.width,self.count);if(!cancelled && [self activate:i] && !(self.count==5 && i==2))self.selected=i;[self settle];}
- (void)positionLens {CGFloat h=self.host.bounds.size.height,slot=self.host.bounds.size.width/MAX(1,self.count);self.lens.bounds=CGRectMake(0,0,fmax(h-10,slot-10),h-10);self.lens.center=CGPointMake(slot*(self.selected+.5),h/2);self.lens.layer.cornerRadius=(h-10)/2;self.lens.clipsToBounds=YES;}
- (void)settle {void(^change)(void)=^{self.body.transform=CGAffineTransformIdentity;[self positionLens];};if(UIAccessibilityIsReduceMotionEnabled())change();else [UIView animateWithDuration:.42 delay:0 usingSpringWithDamping:.78 initialSpringVelocity:0 options:UIViewAnimationOptionBeginFromCurrentState|UIViewAnimationOptionAllowUserInteraction animations:change completion:nil];}
- (void)clearBackdrop:(UIView *)v {
 if(v==self.container || v==self.lens || [v isKindOfClass:UIControl.class] || [self.buttons containsObject:v] || [v isKindOfClass:UILabel.class] || [v isKindOfClass:UIImageView.class])return;CGRect r=[v convertRect:v.bounds toView:self.host];if(r.size.width<self.host.bounds.size.width*.75 || r.size.height<self.host.bounds.size.height*.6)return;
 if(v.backgroundColor && CGColorGetAlpha(v.backgroundColor.CGColor)>.05){if(![self.backColors objectForKey:v])[self.backColors setObject:v.backgroundColor forKey:v];v.backgroundColor=UIColor.clearColor;}
 if([v isKindOfClass:UIVisualEffectView.class] && !v.hidden){if(![self.backgrounds containsObject:v])[self.backgrounds addObject:v];v.hidden=YES;return;}for(UIView *child in [v.subviews copy])[self clearBackdrop:child];
}
- (void)update {
 if(self.updating || self.restored || !self.host || !self.count)return;self.updating=YES;
 @try{UIView *host=self.host;UIWindow *window=host.window;if(window && host.superview){CGFloat h=TGSettings.shared.barHeight,inset=TGSettings.shared.barInset;CGRect r=CGRectMake(inset,window.bounds.size.height-window.safeAreaInsets.bottom-10-h,window.bounds.size.width-2*inset,h);CGRect target=[window convertRect:r toView:host.superview];if(!CGRectEqualToRect(host.frame,target))host.frame=target;}
 host.backgroundColor=UIColor.clearColor;host.clipsToBounds=NO;for(UIView *child in [host.subviews copy])[self clearBackdrop:child];self.container.frame=host.bounds;self.body.transform=CGAffineTransformIdentity;self.body.frame=host.bounds;self.body.layer.cornerRadius=host.bounds.size.height/2;self.body.clipsToBounds=YES;self.body.alpha=TGSettings.shared.glassOpacity;self.lens.alpha=TGSettings.shared.glassOpacity;
 CGFloat slot=host.bounds.size.width/self.count;for(NSUInteger i=0;i<self.buttons.count;i++){UIView *b=self.buttons[i];b.frame=[host convertRect:CGRectMake(slot*i,0,slot,host.bounds.size.height) toView:b.superview];b.backgroundColor=UIColor.clearColor;if(!self.dragging && (([b isKindOfClass:UIControl.class] && [(UIControl *)b isSelected]) || (b.accessibilityTraits&UIAccessibilityTraitSelected)))self.selected=i;}
 if(!self.buttons.count && [host isKindOfClass:UITabBar.class]){NSUInteger i=[((UITabBar *)host).items indexOfObject:((UITabBar *)host).selectedItem];if(i!=NSNotFound)self.selected=i;}
 self.selected=MAX(0,MIN((NSInteger)self.count-1,self.selected));if(!self.dragging)[self positionLens];[host bringSubviewToFront:self.lens];TGRecord(host,@"referenceDock");}@finally{self.updating=NO;}
}
- (void)restore {if(self.restored)return;self.restored=YES;objc_setAssociatedObject(self.host,&dockKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);[self.container removeFromSuperview];[self.lens removeFromSuperview];self.host.frame=self.originalFrame;self.host.backgroundColor=self.background;self.host.clipsToBounds=self.clipped;
 for(NSUInteger i=0;i<self.buttons.count;i++){UIView *b=self.buttons[i];b.frame=[self.frames[i] CGRectValue];b.backgroundColor=self.colors[i]==NSNull.null?nil:self.colors[i];if([b isKindOfClass:UIControl.class])[(UIControl *)b removeTarget:self action:@selector(tapped:) forControlEvents:UIControlEventTouchUpInside|UIControlEventPrimaryActionTriggered];}for(UIGestureRecognizer *g in self.gestures)[g.view removeGestureRecognizer:g];for(UIView *v in self.backgrounds)v.hidden=NO;for(UIView *v in self.backColors.keyEnumerator)v.backgroundColor=[self.backColors objectForKey:v];if(self.standard && [self.host isKindOfClass:UITabBar.class]){((UITabBar *)self.host).standardAppearance=self.standard;((UITabBar *)self.host).scrollEdgeAppearance=self.edge;}
}
@end
