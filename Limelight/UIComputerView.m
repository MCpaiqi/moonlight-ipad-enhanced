//
//  UIComputerView.m
//  Moonlight
//
//  Created by Diego Waxemberg on 10/22/14.
//  Copyright (c) 2014 Moonlight Stream. All rights reserved.
//

#import "UIComputerView.h"

@implementation UIComputerView {
    TemporaryHost* _host;
    UIImageView* _hostIcon;
    UILabel* _hostLabel;
    UILabel* _statusLabel;
    UIView* _statusDot;
    UIView* _cardView;
    UIImageView* _hostOverlay;
    UIActivityIndicatorView* _hostSpinner;
    id<HostCallback> _callback;
}
static const float REFRESH_CYCLE = 2.0f;

#if TARGET_OS_TV
static const int ITEM_PADDING = 50;
static const int LABEL_DY = 40;
#else
static const int ITEM_PADDING = 0;
#endif

- (id) init {
    self = [super init];
        
#if TARGET_OS_TV
    self.frame = CGRectMake(0, 0, 400, 400);
    _hostIcon = [[UIImageView alloc] initWithFrame:self.frame];
    [_hostIcon setImage:[UIImage imageNamed:@"Computer"]];

    self.layer.shadowColor = [[UIColor blackColor] CGColor];
    self.layer.shadowOffset = CGSizeMake(5,8);
    self.layer.shadowOpacity = 0.3;

    _hostLabel = [[UILabel alloc] init];
    _hostLabel.textColor = [UIColor whiteColor];

    _hostOverlay = [[UIImageView alloc] initWithFrame:CGRectMake(self.frame.size.width / 3, _hostIcon.frame.size.height / 4, _hostIcon.frame.size.width / 3, self.frame.size.height / 3)];
    _hostSpinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleLarge];
    _hostSpinner.color = [UIColor whiteColor];
    [_hostSpinner setFrame:_hostOverlay.frame];
    _hostSpinner.userInteractionEnabled = NO;
    _hostSpinner.hidesWhenStopped = YES;

    [self addSubview:_hostLabel];
    [self addSubview:_hostIcon];

    _hostIcon.clipsToBounds = NO;
    _hostIcon.adjustsImageWhenAncestorFocused = YES;
    _hostIcon.masksFocusEffectToContents = YES;
    
    _hostOverlay.masksFocusEffectToContents = YES;
    _hostOverlay.adjustsImageWhenAncestorFocused = NO;
    
    [_hostIcon.overlayContentView addSubview:_hostOverlay];
    [_hostIcon.overlayContentView addSubview:_hostSpinner];
#else
    BOOL isPad = ([UIDevice currentDevice].userInterfaceIdiom == UIUserInterfaceIdiomPad);
    CGFloat cardW = isPad ? 220.0 : 148.0;
    CGFloat cardH = isPad ? 240.0 : 168.0;
    self.frame = CGRectMake(0, 0, cardW, cardH);

    self.layer.shadowColor = [[UIColor blackColor] CGColor];
    self.layer.shadowOffset = CGSizeMake(0, 10);
    self.layer.shadowOpacity = 0.35;
    self.layer.shadowRadius = 18.0;

    _cardView = [[UIView alloc] initWithFrame:self.bounds];
    _cardView.userInteractionEnabled = NO;
    _cardView.backgroundColor = [UIColor colorWithRed:0.102 green:0.122 blue:0.169 alpha:1.0];
    _cardView.layer.cornerRadius = 22.0;
    _cardView.layer.cornerCurve = kCACornerCurveContinuous;
    _cardView.layer.borderWidth = 1.0;
    _cardView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.10].CGColor;
    _cardView.clipsToBounds = YES;
    [self addSubview:_cardView];

    CGFloat iconSize = isPad ? 96.0 : 64.0;
    _hostIcon = [[UIImageView alloc] initWithFrame:CGRectMake((cardW - iconSize) / 2.0, isPad ? 38.0 : 24.0, iconSize, iconSize)];
    _hostIcon.contentMode = UIViewContentModeScaleAspectFit;
    UIImageSymbolConfiguration *iconConfig = [UIImageSymbolConfiguration configurationWithPointSize:isPad ? 58.0 : 38.0 weight:UIImageSymbolWeightLight];
    UIImage *displayImg = [UIImage systemImageNamed:@"desktopcomputer" withConfiguration:iconConfig];
    if (displayImg != nil) {
        _hostIcon.image = displayImg;
        _hostIcon.tintColor = [UIColor colorWithRed:0.784 green:0.753 blue:1.0 alpha:1.0];
    } else {
        [_hostIcon setImage:[UIImage imageNamed:@"Computer"]];
    }
    [_cardView addSubview:_hostIcon];

    _statusDot = [[UIView alloc] initWithFrame:CGRectMake(cardW - 24.0, 14.0, 10.0, 10.0)];
    _statusDot.layer.cornerRadius = 5.0;
    _statusDot.backgroundColor = [UIColor colorWithWhite:0.5 alpha:0.6];
    _statusDot.hidden = YES;
    [_cardView addSubview:_statusDot];

    _hostLabel = [[UILabel alloc] initWithFrame:CGRectMake(14.0, CGRectGetMaxY(_hostIcon.frame) + (isPad ? 18.0 : 12.0), cardW - 28.0, isPad ? 26.0 : 22.0)];
    _hostLabel.textColor = [UIColor whiteColor];
    _hostLabel.font = [UIFont systemFontOfSize:isPad ? 17.0 : 14.0 weight:UIFontWeightSemibold];
    _hostLabel.textAlignment = NSTextAlignmentCenter;
    _hostLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [_cardView addSubview:_hostLabel];

    _statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(14.0, CGRectGetMaxY(_hostLabel.frame) + 4.0, cardW - 28.0, 18.0)];
    _statusLabel.textColor = [UIColor colorWithRed:0.612 green:0.659 blue:0.741 alpha:1.0];
    _statusLabel.font = [UIFont systemFontOfSize:isPad ? 13.0 : 11.0 weight:UIFontWeightMedium];
    _statusLabel.textAlignment = NSTextAlignmentCenter;
    _statusLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [_cardView addSubview:_statusLabel];

    CGFloat overlaySize = isPad ? 30.0 : 22.0;
    _hostOverlay = [[UIImageView alloc] initWithFrame:CGRectMake(CGRectGetMaxX(_hostIcon.frame) - overlaySize * 0.7, CGRectGetMaxY(_hostIcon.frame) - overlaySize * 0.7, overlaySize, overlaySize)];
    _hostOverlay.contentMode = UIViewContentModeScaleAspectFit;
    [_cardView addSubview:_hostOverlay];

    _hostSpinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    _hostSpinner.color = [UIColor whiteColor];
    _hostSpinner.center = CGPointMake(cardW - 19.0, 19.0);
    _hostSpinner.userInteractionEnabled = NO;
    _hostSpinner.hidesWhenStopped = YES;
    [_cardView addSubview:_hostSpinner];

    // Allow the button style to change when moused over
    self.pointerInteractionEnabled = YES;
#endif

    [self addTarget:self action:@selector(hostButtonSelected:) forControlEvents:UIControlEventTouchDown];
    [self addTarget:self action:@selector(hostButtonDeselected:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchCancel | UIControlEventTouchDragExit];
    
    return self;
}

- (void) hostButtonSelected:(id)sender {
#if !TARGET_OS_TV
    [UIView animateWithDuration:0.12 animations:^{
        self.transform = CGAffineTransformMakeScale(0.96, 0.96);
        self->_cardView.alpha = 0.8;
    }];
#else
    _hostIcon.layer.opacity = 0.5f;
    _hostSpinner.layer.opacity = 0.5f;
    _hostOverlay.layer.opacity = 0.5f;
#endif
}

- (void) hostButtonDeselected:(id)sender {
#if !TARGET_OS_TV
    [UIView animateWithDuration:0.18 animations:^{
        self.transform = CGAffineTransformIdentity;
        self->_cardView.alpha = 1.0;
    }];
#else
    _hostIcon.layer.opacity = 1.0f;
    _hostSpinner.layer.opacity = 1.0f;
    _hostOverlay.layer.opacity = 1.0f;
#endif
}

- (id) initForAddWithCallback:(id<HostCallback>)callback {
    self = [self init];
    _callback = callback;
    
    [self addTarget:self action:@selector(addClicked) forControlEvents:UIControlEventPrimaryActionTriggered];
    
    [_hostLabel setText:MLString(@"host.add_manually", @"Add Host Manually")];
#if TARGET_OS_TV
    [_hostLabel sizeToFit];
    [_hostOverlay setImage:[UIImage imageNamed:@"AddOverlayIcon"]];
#else
    BOOL isPad = ([UIDevice currentDevice].userInterfaceIdiom == UIUserInterfaceIdiomPad);
    _cardView.backgroundColor = [UIColor colorWithRed:0.086 green:0.102 blue:0.145 alpha:1.0];
    _cardView.layer.borderColor = [UIColor colorWithRed:0.486 green:0.424 blue:0.965 alpha:0.35].CGColor;
    UIImageSymbolConfiguration *plusConfig = [UIImageSymbolConfiguration configurationWithPointSize:isPad ? 52.0 : 36.0 weight:UIImageSymbolWeightLight];
    UIImage *plusImg = [UIImage systemImageNamed:@"plus.circle" withConfiguration:plusConfig];
    if (plusImg != nil) {
        _hostIcon.image = plusImg;
        _hostIcon.tintColor = [UIColor colorWithRed:0.486 green:0.424 blue:0.965 alpha:1.0];
    } else {
        [_hostOverlay setImage:[UIImage imageNamed:@"AddOverlayIcon"]];
    }
    _statusLabel.text = @"IP / Hostname";
#endif
    
    [self updateBounds];
        
    return self;
}

- (id) initWithComputer:(TemporaryHost*)host andCallback:(id<HostCallback>)callback {
    self = [self init];
    _host = host;
    _callback = callback;
    
#if !TARGET_OS_TV
    UIContextMenuInteraction* rightClickInteraction = [[UIContextMenuInteraction alloc] initWithDelegate:self];
    [self addInteraction:rightClickInteraction];
#else
    UILongPressGestureRecognizer* longPressRecognizer = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(hostLongClicked:)];
    [self addGestureRecognizer:longPressRecognizer];
#endif
    
    [self addTarget:self action:@selector(hostClicked) forControlEvents:UIControlEventPrimaryActionTriggered];
    
    [self updateContentsForHost:host];

    return self;
}

- (void)didMoveToSuperview {
    // Start our update loop when we are added to our cell
    if (self.superview != nil && _host != nil) {
        [self updateLoop];
    }
}

- (void) updateBounds {
#if TARGET_OS_TV
    float x = FLT_MAX;
    float y = FLT_MAX;
    float width = 0;
    float height;
    
    float iconX = _hostIcon.frame.origin.x + _hostIcon.frame.size.width / 2;
    _hostLabel.center = CGPointMake(iconX, _hostIcon.frame.origin.y + _hostIcon.frame.size.height + LABEL_DY);
    
    x = MIN(x, _hostIcon.frame.origin.x);
    x = MIN(x, _hostLabel.frame.origin.x);
    
    y = MIN(y, _hostIcon.frame.origin.y);
    y = MIN(y, _hostLabel.frame.origin.y);

    width = MAX(width, _hostIcon.frame.size.width);
    width = MAX(width, _hostLabel.frame.size.width);
    
    height = _hostIcon.frame.size.height +
        _hostLabel.frame.size.height +
        LABEL_DY / 2;
    
    self.bounds = CGRectMake(x - ITEM_PADDING, y - ITEM_PADDING, width + 2 * ITEM_PADDING, height + 2 * ITEM_PADDING);
#else
    self.focusEffect = [UIFocusHaloEffect effectWithRoundedRect:self.bounds
                                                  cornerRadius:22.0
                                                         curve:kCACornerCurveContinuous];
#endif
}

- (void) updateContentsForHost:(TemporaryHost*)host {
    _hostLabel.text = _host.name;
#if TARGET_OS_TV
    [_hostLabel sizeToFit];
#endif
    
    if (host.state == StateOnline) {
        [_hostSpinner stopAnimating];
#if !TARGET_OS_TV
        _statusDot.hidden = NO;
#endif
        if (host.pairState == PairStateUnpaired) {
#if !TARGET_OS_TV
            _statusDot.backgroundColor = [UIColor colorWithRed:0.96 green:0.65 blue:0.14 alpha:1.0];
            _statusLabel.text = MLString(@"host.status.online_unpaired", @"Online · Not Paired");
            _statusLabel.textColor = [UIColor colorWithRed:0.96 green:0.75 blue:0.35 alpha:1.0];
            _hostOverlay.image = [UIImage systemImageNamed:@"lock.circle.fill"];
            _hostOverlay.tintColor = [UIColor colorWithRed:0.96 green:0.65 blue:0.14 alpha:1.0];
            _hostIcon.alpha = 1.0;
#else
            [_hostOverlay setImage:[UIImage imageNamed:@"LockedOverlayIcon"]];
#endif
        }
        else {
#if !TARGET_OS_TV
            _statusDot.backgroundColor = [UIColor colorWithRed:0.20 green:0.83 blue:0.60 alpha:1.0];
            _statusLabel.text = MLString(@"host.status.online_paired", @"Online · Paired");
            _statusLabel.textColor = [UIColor colorWithRed:0.35 green:0.88 blue:0.68 alpha:1.0];
            _hostOverlay.image = nil;
            _hostIcon.alpha = 1.0;
#else
            [_hostOverlay setImage:nil];
#endif
        }
    }
    else if (host.state == StateOffline) {
        [_hostSpinner stopAnimating];
#if !TARGET_OS_TV
        _statusDot.hidden = NO;
        _statusDot.backgroundColor = [UIColor colorWithWhite:0.45 alpha:1.0];
        _statusLabel.text = MLString(@"host.status.offline", @"Offline");
        _statusLabel.textColor = [UIColor colorWithRed:0.55 green:0.59 blue:0.66 alpha:1.0];
        _hostOverlay.image = nil;
        _hostIcon.alpha = 0.45;
#else
        [_hostOverlay setImage:[UIImage imageNamed:@"ErrorOverlayIcon"]];
#endif
    }
    else {
        [_hostSpinner startAnimating];
#if !TARGET_OS_TV
        _statusDot.hidden = YES;
        _statusLabel.text = MLString(@"host.status.connecting", @"Connecting...");
        _statusLabel.textColor = [UIColor colorWithRed:0.612 green:0.659 blue:0.741 alpha:1.0];
        _hostOverlay.image = nil;
        _hostIcon.alpha = 0.75;
#endif
    }
    
    [self updateBounds];
}

- (void) updateLoop {
    // Stop immediately if the view has been detached
    if (self.superview == nil) {
        return;
    }
    
    [self updateContentsForHost:_host];
    
    // Queue the next refresh cycle
    [self performSelector:@selector(updateLoop) withObject:self afterDelay:REFRESH_CYCLE];
}

- (void) hostLongClicked:(UILongPressGestureRecognizer*)gesture {
    if (gesture.state == UIGestureRecognizerStateBegan) {
        [_callback hostLongClicked:_host view:self];
    }
}

#if !TARGET_OS_TV
- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)interaction
                        configurationForMenuAtLocation:(CGPoint)location {
    [self cancelTrackingWithEvent:nil];
    
    [_callback hostLongClicked:_host view:self];
    return nil;
}
#endif

- (void) hostClicked {
    [_callback hostClicked:_host view:self];
}

- (void) addClicked {
    [_callback addHostClicked];
}

@end
