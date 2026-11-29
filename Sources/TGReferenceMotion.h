#import <UIKit/UIKit.h>
static inline CGFloat TGRubber(CGFloat delta,CGFloat limit,CGFloat resistance){return limit*delta/(resistance+fabs(delta));}
static inline NSUInteger TGNearest(CGFloat x,CGFloat width,NSUInteger count){return count && width>0?MIN(count-1,(NSUInteger)fmax(0,floor(x/width*count))):0;}
