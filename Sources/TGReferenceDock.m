#import "TGFloatingBar.h"
#import "TGSettings.h"
#import "TGCompatibility.h"
#import "TGReferenceMotion.h"
#import <objc/runtime.h>
#import <stdlib.h>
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
@property(nonatomic,strong) NSMapTable<UIView *,NSValue *> *iconFrames;
@property(nonatomic,strong) NSMapTable<UIView *,NSNumber *> *labelStates;
@property(nonatomic,strong) NSArray *itemTitles;
@property(nonatomic,strong) UIImage *selectionImage;
@property(nonatomic,strong) UIView *rail;
@property(nonatomic,strong) UIView *surface;
@property(nonatomic,strong) NSMutableArray<UIImageView *> *displayIcons;
@property(nonatomic,strong) NSMapTable<UIImageView *,NSNumber *> *imageAlphas;
@property(nonatomic,strong) NSCache<UIImage *,UIImage *> *croppedImages;
@property(nonatomic) BOOL strongMaterial;
@property(nonatomic) CGFloat upwardReach;
@property(nonatomic,strong) UIVisualEffectView *lens;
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
  _host=host;_buttons=[buttons copy];_originalFrame=host.frame;_background=host.backgroundColor;_clipped=host.clipsToBounds;_gestures=[NSMutableArray new];_backgrounds=[NSMutableArray new];_backColors=[NSMapTable weakToStrongObjectsMapTable];_iconFrames=[NSMapTable weakToStrongObjectsMapTable];_labelStates=[NSMapTable weakToStrongObjectsMapTable];
  _imageAlphas=[NSMapTable weakToStrongObjectsMapTable];_croppedImages=[NSCache new];_displayIcons=[NSMutableArray new];
  NSMutableArray *frames=[NSMutableArray new],*colors=[NSMutableArray new];
  for(UIView *b in buttons){[frames addObject:[NSValue valueWithCGRect:b.frame]];[colors addObject:b.backgroundColor?:NSNull.null];if([b isKindOfClass:UIControl.class])[(UIControl *)b addTarget:self action:@selector(tapped:) forControlEvents:UIControlEventTouchUpInside|UIControlEventPrimaryActionTriggered];else{UITapGestureRecognizer *t=[[UITapGestureRecognizer alloc]initWithTarget:self action:@selector(tapped:)];t.cancelsTouchesInView=NO;t.delegate=self;[b addGestureRecognizer:t];[_gestures addObject:t];}}
  _frames=frames;_colors=colors;
  if([host isKindOfClass:UITabBar.class]){
      UITabBar *bar=(id)host;
      _standard=[bar.standardAppearance copy];_edge=[bar.scrollEdgeAppearance copy];_selectionImage=bar.selectionIndicatorImage;
      UIGraphicsImageRenderer *pixel=[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(1,1)];
      UIImage *transparent=[pixel imageWithActions:^(UIGraphicsImageRendererContext *context) {}];
      bar.selectionIndicatorImage=transparent;
      NSMutableArray *titles=[NSMutableArray new];for(UITabBarItem *item in bar.items)[titles addObject:item.title?:NSNull.null];_itemTitles=titles;
      UITabBarAppearance *appearance=[bar.standardAppearance copy];
      appearance.backgroundEffect=nil;appearance.backgroundColor=UIColor.clearColor;appearance.backgroundImage=nil;
      appearance.shadowColor=UIColor.clearColor;appearance.selectionIndicatorImage=transparent;
      bar.standardAppearance=appearance;bar.scrollEdgeAppearance=appearance;
  }
  _rail=[UIView new];_rail.accessibilityIdentifier=@"TikTokGlass.ReferenceDock";_rail.userInteractionEnabled=NO;_rail.accessibilityElementsHidden=YES;
  self.strongMaterial=[TGSettings.shared enabled:@"strongGlass"];
  UIGlassEffect *effect=[UIGlassEffect effectWithStyle:self.strongMaterial?UIGlassEffectStyleRegular:UIGlassEffectStyleClear];effect.interactive=YES;
  _lens=[[UIVisualEffectView alloc]initWithEffect:effect];_lens.accessibilityIdentifier=@"TikTokGlass.ActiveGlass";
  _lens.userInteractionEnabled=NO;_lens.accessibilityElementsHidden=YES;
  _surface=[UIView new];_surface.accessibilityIdentifier=@"TikTokGlass.DockSurface";_surface.userInteractionEnabled=NO;_surface.accessibilityElementsHidden=YES;_surface.clipsToBounds=NO;
  [_surface addSubview:_rail];[_surface addSubview:_lens];[host addSubview:_surface];
  UIPanGestureRecognizer *pan=[[UIPanGestureRecognizer alloc]initWithTarget:self action:@selector(panned:)];pan.delegate=self;pan.maximumNumberOfTouches=1;[host addGestureRecognizer:pan];[_gestures addObject:pan];[self observeLayout];[self update];
 }return self;
}
- (void)observeLayout {
 TGWeakDock *box=[TGWeakDock new];box.dock=self;objc_setAssociatedObject(self.host,&dockKey,box,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 static NSMutableSet *classes;if(!classes)classes=[NSMutableSet new];Class cls=self.host.class;NSString *name=NSStringFromClass(cls);if([classes containsObject:name])return;
 Method method=class_getInstanceMethod(cls,@selector(layoutSubviews));if(!method)return;NSMethodSignature *sig=[NSMethodSignature signatureWithObjCTypes:method_getTypeEncoding(method)];if(sig.numberOfArguments!=2 || strcmp(sig.methodReturnType,@encode(void)))return;
 IMP old=method_getImplementation(method);IMP replacement=imp_implementationWithBlock(^(UIView *v){((void(*)(id,SEL))old)(v,@selector(layoutSubviews));TGWeakDock *ref=objc_getAssociatedObject(v,&dockKey);[ref.dock update];});class_replaceMethod(cls,@selector(layoutSubviews),replacement,method_getTypeEncoding(method));[classes addObject:name];
}
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g{return [TGSettings.shared enabled:@"dragNavigation"] && self.count>1 && !UIAccessibilityIsVoiceOverRunning();}
- (BOOL)activate:(NSUInteger)i {
 if(i>=self.count)return NO;
 if(!self.buttons.count && [self.host isKindOfClass:UITabBar.class]){UITabBar *bar=(id)self.host;if(![bar.delegate respondsToSelector:@selector(tabBar:didSelectItem:)])return NO;bar.selectedItem=bar.items[i];[bar.delegate tabBar:bar didSelectItem:bar.items[i]];return YES;}
 UIView *button=self.buttons[i];
 NSMutableArray<UIView *> *queue=[NSMutableArray arrayWithObject:button];
 for(NSUInteger index=0;index<queue.count && index<80;index++){
     UIView *view=queue[index];
     if(view.hidden || !view.userInteractionEnabled)continue;
     if([view isKindOfClass:UIControl.class]){
         UIControl *control=(id)view;
         if(control.enabled){
             BOOL primary=NO,touch=NO;
             for(id target in control.allTargets)if(target!=self){
                 primary|=[control actionsForTarget:target forControlEvent:UIControlEventPrimaryActionTriggered].count>0;
                 touch|=[control actionsForTarget:target forControlEvent:UIControlEventTouchUpInside].count>0;
             }
             if(primary || touch){
                 [control sendActionsForControlEvents:primary?UIControlEventPrimaryActionTriggered:UIControlEventTouchUpInside];
                 if([TGSettings.shared enabled:@"haptics"])[[UISelectionFeedbackGenerator new] selectionChanged];
                 return YES;
             }
         }
     }
     [queue addObjectsFromArray:view.subviews];
 }
 // Standard accessibility activation supports custom UIKit controls without private selectors.
 return [button accessibilityActivate];
}
- (void)tapped:(id)sender {UIView *b=[sender isKindOfClass:UIGestureRecognizer.class]?[(UIGestureRecognizer *)sender view]:sender;NSUInteger i=[self.buttons indexOfObject:b];if(i!=NSNotFound && !(self.count==5 && i==2)){self.selected=i;[self settle];}}
- (void)panned:(UIPanGestureRecognizer *)pan {CGPoint p=[pan locationInView:self.host];if(pan.state==UIGestureRecognizerStateBegan)[self beginTrackingAt:p];if(pan.state==UIGestureRecognizerStateChanged)[self trackAt:p];if(pan.state==UIGestureRecognizerStateEnded || pan.state==UIGestureRecognizerStateCancelled || pan.state==UIGestureRecognizerStateFailed)[self endTrackingAt:p cancelled:pan.state!=UIGestureRecognizerStateEnded];}
- (void)beginTrackingAt:(CGPoint)p {
    self.dragging=YES;self.down=p;
    CALayer *visible=self.lens.layer.presentationLayer;
    CGPoint center=visible ? visible.position : self.lens.center;
    [self.lens.layer removeAllAnimations];self.lens.center=center;
    self.dragOffset=fabs(p.x-center.x)<self.lens.bounds.size.width/2 ? p.x-center.x : 0;
    [self trackAt:p];
}
- (void)trackAt:(CGPoint)p {
 CGFloat w=self.host.bounds.size.width,h=self.host.bounds.size.height,slot=w/MAX(1,self.count),pointer=p.x-self.dragOffset,elastic=fmax(0,fmin(2,[TGSettings.shared number:@"elasticity"]));CGFloat inside=fmax(slot/2,fmin(w-slot/2,pointer)),px=TGRubber(pointer-inside,5.4*elastic,48),py=TGRubber(p.y-self.down.y,fmin(6.5,h*.16)*.72*elastic,40);CGFloat extra=UIAccessibilityIsReduceMotionEnabled()?0:2;
 CGFloat lh=h*[TGSettings.shared number:@"lensHeight"],lw=fmax(lh*1.5,slot*[TGSettings.shared number:@"lensWidth"]);
 CGFloat topRoom=self.host.window ? CGRectGetMinY([self.host convertRect:self.host.bounds toView:self.host.window])-self.host.window.safeAreaInsets.top : 700;
 CGFloat stretch=fmax(0,fmin(3,[TGSettings.shared number:@"upwardStretch"]));
 self.upwardReach=UIAccessibilityIsReduceMotionEnabled()?0:fmin(fmax(0,topRoom),fmax(0,self.down.y-p.y)*stretch);
 CGFloat capsuleGrowth=self.upwardReach*fmax(0,fmin(.5,[TGSettings.shared number:@"capsuleStretch"]));
 self.rail.transform=CGAffineTransformIdentity;
 self.rail.frame=CGRectMake(0,4-self.upwardReach,w,h-8+self.upwardReach);
 self.rail.layer.cornerRadius=fmin((h-8)/2,30);
 self.lens.bounds=CGRectMake(0,0,lw+extra*2,lh+extra*2+capsuleGrowth);
 self.lens.center=CGPointMake(inside+px,h/2+py-capsuleGrowth/2);
 self.lens.layer.cornerRadius=fmin((lh+extra*2)/2,[TGSettings.shared number:@"lensCorners"]*(lh+extra*2)/2);
 [self updateIconMagnification];
}
- (void)endTrackingAt:(CGPoint)p cancelled:(BOOL)cancelled {
    if(!self.dragging)return;
    BOOL horizontalCommit=self.upwardReach<40;
    self.dragging=NO;self.upwardReach=0;
    NSUInteger i=TGNearest(p.x-self.dragOffset,self.host.bounds.size.width,self.count);
    if(!cancelled && horizontalCommit && [self activate:i] && !(self.count==5 && i==2))self.selected=i;
    [self settle];
}
- (void)positionLens {CGFloat h=self.host.bounds.size.height,slot=self.host.bounds.size.width/MAX(1,self.count),lh=h*[TGSettings.shared number:@"lensHeight"],lw=fmax(lh*1.5,slot*[TGSettings.shared number:@"lensWidth"]);self.lens.bounds=CGRectMake(0,0,lw,lh);self.lens.center=CGPointMake(slot*(self.selected+.5),h/2);self.lens.layer.cornerRadius=lh/2*[TGSettings.shared number:@"lensCorners"];self.lens.clipsToBounds=YES;}
- (void)normalizeIcons:(UIView *)button {
 NSMutableArray *queue=[NSMutableArray arrayWithObject:button],*icons=[NSMutableArray new];CGRect unionRect=CGRectNull;
 for(NSUInteger i=0;i<queue.count && i<100;i++){UIView *v=queue[i];if([v isKindOfClass:UIVisualEffectView.class])continue;NSString *name=NSStringFromClass(v.class).lowercaseString;if([name containsString:@"badge"])continue;
 if([v isKindOfClass:UILabel.class]){UILabel *label=(id)v;if(label.text.length && [label.text rangeOfCharacterFromSet:NSCharacterSet.letterCharacterSet].location!=NSNotFound){if(![self.labelStates objectForKey:v])[self.labelStates setObject:@(v.hidden) forKey:v];v.hidden=![TGSettings.shared enabled:@"showTabLabels"] || [[self.labelStates objectForKey:v] boolValue];}}
 if([v isKindOfClass:UIImageView.class] && ((UIImageView *)v).image && !v.hidden && (v.alpha>.05 || [[self.imageAlphas objectForKey:(id)v] doubleValue]>.05) && v.bounds.size.width>=12 && v.bounds.size.height>=12 && v.bounds.size.width<100 && v.bounds.size.height<100){if(![self.iconFrames objectForKey:v])[self.iconFrames setObject:[NSValue valueWithCGRect:v.frame] forKey:v];[icons addObject:v];unionRect=CGRectUnion(unionRect,[v convertRect:v.bounds toView:button]);}
 [queue addObjectsFromArray:v.subviews];}
 if(CGRectIsNull(unionRect) || CGRectIsEmpty(unionRect))return;CGFloat size=[TGSettings.shared number:@"iconSize"],scale=fmin(size/unionRect.size.width,size/unionRect.size.height);CGPoint target=CGPointMake(button.bounds.size.width/2,button.bounds.size.height/2+[TGSettings.shared number:@"iconOffset"]);
 for(UIView *v in icons){CGRect r=[v convertRect:v.bounds toView:button];r=CGRectMake(target.x+(r.origin.x-CGRectGetMidX(unionRect))*scale,target.y+(r.origin.y-CGRectGetMidY(unionRect))*scale,r.size.width*scale,r.size.height*scale);v.frame=[button convertRect:r toView:v.superview];}
}
- (UIImage *)trimmedImage:(UIImage *)image {
    UIImage *cached=[self.croppedImages objectForKey:image];
    if(cached)return cached;
    CGImageRef source=image.CGImage;
    if(!source)return image;
    size_t width=CGImageGetWidth(source),height=CGImageGetHeight(source);
    if(!width || !height || width>512 || height>512)return image;
    unsigned char *pixels=calloc(width*height,4);
    if(!pixels)return image;
    CGColorSpaceRef space=CGColorSpaceCreateDeviceRGB();
    CGContextRef context=CGBitmapContextCreate(pixels,width,height,8,width*4,space,kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(space);
    if(!context){free(pixels);return image;}
    CGContextDrawImage(context,CGRectMake(0,0,width,height),source);
    size_t minX=width,minY=height,maxX=0,maxY=0;
    for(size_t y=0;y<height;y++)for(size_t x=0;x<width;x++)if(pixels[(y*width+x)*4+3]>20){minX=MIN(minX,x);minY=MIN(minY,y);maxX=MAX(maxX,x);maxY=MAX(maxY,y);}
    CGContextRelease(context);free(pixels);
    UIImage *result=image;
    if(minX<=maxX && minY<=maxY){
        CGImageRef crop=CGImageCreateWithImageInRect(source,CGRectMake(minX,minY,maxX-minX+1,maxY-minY+1));
        if(crop){result=[[UIImage imageWithCGImage:crop scale:image.scale orientation:image.imageOrientation] imageWithRenderingMode:image.renderingMode];CGImageRelease(crop);}
    }
    [self.croppedImages setObject:result forKey:image];
    return result;
}
- (void)displayArtworkForButton:(UIView *)button index:(NSUInteger)index {
    NSMutableArray<UIView *> *queue=[NSMutableArray arrayWithObject:button];
    UIImageView *source=nil;
    for(NSUInteger n=0;n<queue.count && n<100;n++){
        UIView *view=queue[n];NSString *name=NSStringFromClass(view.class).lowercaseString;
        if(view.hidden || [name containsString:@"badge"] || [view isKindOfClass:UIVisualEffectView.class])continue;
        if([view isKindOfClass:UIImageView.class]){
            UIImageView *candidate=(id)view;
            NSNumber *saved=[self.imageAlphas objectForKey:candidate];
            if(candidate.image && (saved?saved.doubleValue:candidate.alpha)>.05){
                if(!source || candidate.image.size.width*candidate.image.size.height>source.image.size.width*source.image.size.height)source=candidate;
            }
        }
        [queue addObjectsFromArray:view.subviews];
    }
    UIImageView *icon=self.displayIcons[index];icon.hidden=source==nil;
    if(!source)return;
    icon.image=[self trimmedImage:source.image];icon.tintColor=source.tintColor ?: button.tintColor;
    CGFloat size=[TGSettings.shared number:@"iconSize"],slot=self.host.bounds.size.width/self.count;
    icon.transform=CGAffineTransformIdentity;
    icon.frame=CGRectMake(slot*(index+.5)-size/2,self.host.bounds.size.height/2-size/2+[TGSettings.shared number:@"iconOffset"],size,size);
    // The existing Create control can have several layers. Keep its complete original artwork.
    if(self.count==5 && index==2){icon.hidden=YES;return;}
    for(UIView *view in queue)if([view isKindOfClass:UIImageView.class] && !view.hidden){
        UIImageView *original=(id)view;
        if(![self.imageAlphas objectForKey:original])[self.imageAlphas setObject:@(original.alpha) forKey:original];
        original.alpha=0;
    }
}
- (void)updateIconMagnification {
    CGFloat strength=fmax(1,fmin(1.4,[TGSettings.shared number:@"iconMagnification"]));
    for(UIImageView *icon in self.displayIcons){
        CGFloat distance=fabs(icon.center.x-self.lens.center.x);
        CGFloat fraction=fmax(0,1-distance/fmax(self.lens.bounds.size.width*.6,1));
        CGFloat scale=1+(strength-1)*fraction;
        icon.transform=CGAffineTransformMakeScale(scale,scale);
    }
}
- (void)settle {
    void(^change)(void)=^{self.rail.transform=CGAffineTransformIdentity;self.rail.frame=CGRectInset(self.host.bounds,0,4);[self positionLens];[self updateIconMagnification];};
    if(UIAccessibilityIsReduceMotionEnabled())change();else [UIView animateWithDuration:.42 delay:0 usingSpringWithDamping:.78 initialSpringVelocity:0 options:UIViewAnimationOptionBeginFromCurrentState|UIViewAnimationOptionAllowUserInteraction animations:change completion:nil];
}
- (void)clearBackdrop:(UIView *)v {
 if(v==self.surface || v==self.rail || v==self.lens || [v isKindOfClass:UIControl.class] || [self.buttons containsObject:v] || [v isKindOfClass:UILabel.class] || [v isKindOfClass:UIImageView.class])return;CGRect r=[v convertRect:v.bounds toView:self.host];if(r.size.width<self.host.bounds.size.width*.75 || r.size.height<self.host.bounds.size.height*.6)return;
 if(v.backgroundColor && CGColorGetAlpha(v.backgroundColor.CGColor)>.05){if(![self.backColors objectForKey:v])[self.backColors setObject:v.backgroundColor forKey:v];v.backgroundColor=UIColor.clearColor;}
 if([v isKindOfClass:UIVisualEffectView.class] && !v.hidden){if(![self.backgrounds containsObject:v])[self.backgrounds addObject:v];v.hidden=YES;return;}for(UIView *child in [v.subviews copy])[self clearBackdrop:child];
}
- (void)update {
 if(self.updating || self.restored || !self.host || !self.count)return;self.updating=YES;
 @try{UIView *host=self.host;UIWindow *window=host.window;if(window && host.superview){CGFloat h=TGSettings.shared.barHeight,inset=TGSettings.shared.barInset;CGRect r=CGRectMake(inset,window.bounds.size.height-window.safeAreaInsets.bottom-[TGSettings.shared number:@"barBottom"]-h,window.bounds.size.width-2*inset,h);CGRect target=[window convertRect:r toView:host.superview];if(!CGRectEqualToRect(host.frame,target))host.frame=target;}
 UIView *surfaceParent=window ?: host;
 if(self.surface.superview!=surfaceParent)[surfaceParent addSubview:self.surface];
 self.surface.frame=[host convertRect:host.bounds toView:surfaceParent];
 while(self.displayIcons.count<self.count){UIImageView *icon=[UIImageView new];icon.contentMode=UIViewContentModeScaleAspectFit;icon.userInteractionEnabled=NO;[self.surface insertSubview:icon belowSubview:self.lens];[self.displayIcons addObject:icon];}
 host.backgroundColor=UIColor.clearColor;host.clipsToBounds=NO;for(UIView *child in [host.subviews copy])[self clearBackdrop:child];
 if(!self.dragging){self.rail.frame=CGRectInset(host.bounds,0,4);self.rail.layer.cornerRadius=self.rail.bounds.size.height/2;}
 self.rail.layer.borderWidth=1.0/fmax(host.traitCollection.displayScale,1);
 self.rail.layer.borderColor=[UIColor.separatorColor resolvedColorWithTraitCollection:host.traitCollection].CGColor;
 self.lens.alpha=TGSettings.shared.glassOpacity;
 BOOL strong=[TGSettings.shared enabled:@"strongGlass"];
 if(strong!=self.strongMaterial){UIGlassEffect *effect=[UIGlassEffect effectWithStyle:strong?UIGlassEffectStyleRegular:UIGlassEffectStyleClear];effect.interactive=YES;self.lens.effect=effect;self.strongMaterial=strong;}
 CGFloat slot=host.bounds.size.width/self.count;for(NSUInteger i=0;i<self.buttons.count;i++){UIView *b=self.buttons[i];b.frame=[host convertRect:CGRectMake(slot*i,0,slot,host.bounds.size.height) toView:b.superview];b.backgroundColor=UIColor.clearColor;[b layoutIfNeeded];[self normalizeIcons:b];[self displayArtworkForButton:b index:i];if(!self.dragging && (([b isKindOfClass:UIControl.class] && [(UIControl *)b isSelected]) || (b.accessibilityTraits&UIAccessibilityTraitSelected)))self.selected=i;}
 if(!self.buttons.count && [host isKindOfClass:UITabBar.class]){UITabBar *bar=(id)host;for(NSUInteger i=0;i<bar.items.count && i<self.itemTitles.count;i++)bar.items[i].title=[TGSettings.shared enabled:@"showTabLabels"] && self.itemTitles[i]!=NSNull.null?self.itemTitles[i]:nil;for(UIView *v in host.subviews)if([v isKindOfClass:UIControl.class])[self normalizeIcons:v];}
 if(!self.buttons.count && [host isKindOfClass:UITabBar.class]){NSUInteger i=[((UITabBar *)host).items indexOfObject:((UITabBar *)host).selectedItem];if(i!=NSNotFound)self.selected=i;}
 self.selected=MAX(0,MIN((NSInteger)self.count-1,self.selected));if(!self.dragging)[self positionLens];
 [self.surface sendSubviewToBack:self.rail];[self.surface bringSubviewToFront:self.lens];
 [self updateIconMagnification];
 TGRecord(host,@"referenceDock");}@finally{self.updating=NO;}
}
- (void)restore {if(self.restored)return;self.restored=YES;objc_setAssociatedObject(self.host,&dockKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);[self.surface removeFromSuperview];[self.rail removeFromSuperview];[self.lens removeFromSuperview];for(UIImageView *view in self.imageAlphas.keyEnumerator)view.alpha=[[self.imageAlphas objectForKey:view] doubleValue];self.host.frame=self.originalFrame;self.host.backgroundColor=self.background;self.host.clipsToBounds=self.clipped;
 for(NSUInteger i=0;i<self.buttons.count;i++){UIView *b=self.buttons[i];b.frame=[self.frames[i] CGRectValue];b.backgroundColor=self.colors[i]==NSNull.null?nil:self.colors[i];if([b isKindOfClass:UIControl.class])[(UIControl *)b removeTarget:self action:@selector(tapped:) forControlEvents:UIControlEventTouchUpInside|UIControlEventPrimaryActionTriggered];}for(UIGestureRecognizer *g in self.gestures)[g.view removeGestureRecognizer:g];for(UIView *v in self.backgrounds)v.hidden=NO;for(UIView *v in self.backColors.keyEnumerator)v.backgroundColor=[self.backColors objectForKey:v];for(UIView *v in self.iconFrames.keyEnumerator)v.frame=[[self.iconFrames objectForKey:v] CGRectValue];for(UIView *v in self.labelStates.keyEnumerator)v.hidden=[[self.labelStates objectForKey:v] boolValue];if(self.standard && [self.host isKindOfClass:UITabBar.class]){UITabBar *bar=(id)self.host;bar.standardAppearance=self.standard;bar.scrollEdgeAppearance=self.edge;bar.selectionIndicatorImage=self.selectionImage;for(NSUInteger i=0;i<bar.items.count && i<self.itemTitles.count;i++)bar.items[i].title=self.itemTitles[i]==NSNull.null?nil:self.itemTitles[i];}
}
@end
