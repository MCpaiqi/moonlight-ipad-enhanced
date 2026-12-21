//
//  SettingsViewController.m
//  Moonlight
//
//  Created by Diego Waxemberg on 10/27/14.
//  Copyright (c) 2014 Moonlight Stream. All rights reserved.
//

#import "SettingsViewController.h"
#import "SWRevealViewController.h"
#import "TemporarySettings.h"
#import "DataManager.h"
#import "Utils.h"

#import <VideoToolbox/VideoToolbox.h>
#import <AVFoundation/AVFoundation.h>

enum {
    RESOLUTION_TABLE_SIZE = 7,
    RESOLUTION_TABLE_SAFE_AREA_INDEX = 4,
    RESOLUTION_TABLE_FULL_INDEX = 5,
    RESOLUTION_TABLE_CUSTOM_INDEX = RESOLUTION_TABLE_SIZE - 1,
};

@implementation SettingsViewController {
    NSInteger _bitrate;
    NSInteger _lastSelectedResolutionIndex;
    CGSize _resolutionTable[RESOLUTION_TABLE_SIZE];
    CGSize _lastWindowSize;
    UIEdgeInsets _lastWindowSafeAreaInsets;
    CGFloat _lastWindowNativeScale;

    float _mouseSensitivity;
    float _scrollSensitivity;
    BOOL _remoteDesktopPointerMode;

    // Programmatic pointer controls
    UISegmentedControl *_pointerModeSelector;
    UILabel *_pointerModeHintLabel;
    UISlider *_mouseSensitivitySlider;
    UILabel *_mouseSensitivityValueBadge;
    UISlider *_scrollSensitivitySlider;
    UILabel *_scrollSensitivityValueBadge;

    // Modernized layout references
    UIView *_contentContainer;
    NSLayoutConstraint *_contentLeadingConstraint;
    NSLayoutConstraint *_contentWidthConstraint;
    UILabel *_bitrateValueBadge;
    UILabel *_resolutionPrefixLabel;
    UILabel *_resolutionValueLabel;
}

@dynamic overrideUserInterfaceStyle;

static const int bitrateTable[] = {
    500,
    1000,
    1500,
    2000,
    2500,
    3000,
    4000,
    5000,
    6000,
    7000,
    8000,
    9000,
    10000,
    12000,
    15000,
    18000,
    20000,
    30000,
    40000,
    50000,
    60000,
    70000,
    80000,
    100000,
    120000,
    150000,
};

#pragma mark - Theme Helpers

- (UIColor *)mlCanvasBackgroundColor {
    return [UIColor colorWithRed:0.055 green:0.067 blue:0.094 alpha:1.0]; // #0E1118
}

- (UIColor *)mlCardBackgroundColor {
    return [UIColor colorWithRed:0.102 green:0.122 blue:0.169 alpha:1.0]; // #1A1F2B
}

- (UIColor *)mlAccentColor {
    return [UIColor colorWithRed:0.486 green:0.424 blue:0.965 alpha:1.0]; // #7C6CF6
}

- (UIColor *)mlAccentTextColor {
    return [UIColor colorWithRed:0.784 green:0.753 blue:1.0 alpha:1.0]; // #C8C0FF
}

- (UIColor *)mlSecondaryTextColor {
    return [UIColor colorWithRed:0.612 green:0.659 blue:0.741 alpha:1.0]; // #9CA8BD
}

- (UILabel *)makeBadgeLabel {
    UILabel *badge = [[UILabel alloc] init];
    badge.translatesAutoresizingMaskIntoConstraints = NO;
    badge.font = [UIFont monospacedDigitSystemFontOfSize:13.0 weight:UIFontWeightSemibold];
    badge.textColor = [self mlAccentTextColor];
    badge.backgroundColor = [[self mlAccentColor] colorWithAlphaComponent:0.20];
    badge.textAlignment = NSTextAlignmentCenter;
    badge.layer.cornerRadius = 8.0;
    badge.layer.cornerCurve = kCACornerCurveContinuous;
    badge.clipsToBounds = YES;
    [badge setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [badge setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    return badge;
}

- (UIView *)wrapBadge:(UILabel *)badge {
    UIView *container = [[UIView alloc] init];
    container.translatesAutoresizingMaskIntoConstraints = NO;
    container.backgroundColor = [[self mlAccentColor] colorWithAlphaComponent:0.18];
    container.layer.cornerRadius = 8.0;
    container.layer.cornerCurve = kCACornerCurveContinuous;
    container.layer.borderWidth = 0.5;
    container.layer.borderColor = [[self mlAccentColor] colorWithAlphaComponent:0.35].CGColor;
    badge.backgroundColor = [UIColor clearColor];
    badge.layer.cornerRadius = 0;
    [container addSubview:badge];
    [NSLayoutConstraint activateConstraints:@[
        [badge.topAnchor constraintEqualToAnchor:container.topAnchor constant:3.0],
        [badge.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-3.0],
        [badge.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:8.0],
        [badge.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-8.0],
    ]];
    return container;
}

- (void)styleSegmentedControl:(UISegmentedControl *)control compactFont:(BOOL)compactFont {
    control.translatesAutoresizingMaskIntoConstraints = NO;
    control.selectedSegmentTintColor = [self mlAccentColor];
    control.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];
    CGFloat fontSize = compactFont ? 12.0 : 13.0;
    [control setTitleTextAttributes:@{
        NSForegroundColorAttributeName: [self mlSecondaryTextColor],
        NSFontAttributeName: [UIFont systemFontOfSize:fontSize weight:UIFontWeightMedium]
    } forState:UIControlStateNormal];
    [control setTitleTextAttributes:@{
        NSForegroundColorAttributeName: [UIColor whiteColor],
        NSFontAttributeName: [UIFont systemFontOfSize:fontSize weight:UIFontWeightSemibold]
    } forState:UIControlStateSelected];
    [control setTitleTextAttributes:@{
        NSForegroundColorAttributeName: [UIColor colorWithWhite:1.0 alpha:0.25],
        NSFontAttributeName: [UIFont systemFontOfSize:fontSize weight:UIFontWeightRegular]
    } forState:UIControlStateDisabled];
    [control.heightAnchor constraintGreaterThanOrEqualToConstant:34.0].active = YES;
}

- (void)styleSlider:(UISlider *)slider {
    slider.translatesAutoresizingMaskIntoConstraints = NO;
    slider.minimumTrackTintColor = [self mlAccentColor];
    slider.maximumTrackTintColor = [UIColor colorWithWhite:1.0 alpha:0.15];
    slider.thumbTintColor = [UIColor whiteColor];
}

- (UIView *)makeSectionHeaderWithTitle:(NSString *)title symbolName:(NSString *)symbolName {
    UIStackView *row = [[UIStackView alloc] init];
    row.translatesAutoresizingMaskIntoConstraints = NO;
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentCenter;
    row.spacing = 7.0;

    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:13.0 weight:UIImageSymbolWeightSemibold];
    UIImageView *icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:symbolName withConfiguration:config]];
    icon.tintColor = [self mlAccentColor];
    [icon setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];

    UILabel *label = [[UILabel alloc] init];
    label.text = title;
    label.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightSemibold];
    label.textColor = [self mlSecondaryTextColor];

    [row addArrangedSubview:icon];
    [row addArrangedSubview:label];
    return row;
}

- (UIView *)makeCardWithStack:(UIStackView **)outStack {
    UIView *card = [[UIView alloc] init];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = [self mlCardBackgroundColor];
    card.layer.cornerRadius = 16.0;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.borderWidth = 1.0;
    card.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.08].CGColor;

    UIStackView *stack = [[UIStackView alloc] init];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 14.0;
    [card addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:card.topAnchor constant:16.0],
        [stack.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-16.0],
        [stack.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16.0],
        [stack.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16.0],
    ]];

    if (outStack) {
        *outStack = stack;
    }
    return card;
}

- (UIView *)makeDivider {
    UIView *line = [[UIView alloc] init];
    line.translatesAutoresizingMaskIntoConstraints = NO;
    line.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.07];
    [line.heightAnchor constraintEqualToConstant:0.5].active = YES;
    return line;
}

- (UIStackView *)makeControlBlockWithTitle:(NSString *)title control:(UIView *)control badge:(UILabel *)badge {
    UIStackView *block = [[UIStackView alloc] init];
    block.translatesAutoresizingMaskIntoConstraints = NO;
    block.axis = UILayoutConstraintAxisVertical;
    block.spacing = 8.0;

    UIStackView *titleRow = [[UIStackView alloc] init];
    titleRow.axis = UILayoutConstraintAxisHorizontal;
    titleRow.alignment = UIStackViewAlignmentCenter;
    titleRow.spacing = 8.0;

    UILabel *titleLabel = [[UILabel alloc] init];
    titleLabel.text = title;
    titleLabel.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightMedium];
    titleLabel.textColor = [UIColor colorWithWhite:0.96 alpha:1.0];
    titleLabel.numberOfLines = 1;
    titleLabel.adjustsFontSizeToFitWidth = YES;
    titleLabel.minimumScaleFactor = 0.85;
    [titleRow addArrangedSubview:titleLabel];

    if (badge != nil) {
        UIView *badgePill = [self wrapBadge:badge];
        [titleRow addArrangedSubview:badgePill];
    }

    [block addArrangedSubview:titleRow];
    [block addArrangedSubview:control];
    return block;
}

#pragma mark - Bitrate & Display Resolution Helpers

-(int)getSliderValueForBitrate:(NSInteger)bitrate {
    int i;
    
    for (i = 0; i < (sizeof(bitrateTable) / sizeof(*bitrateTable)); i++) {
        if (bitrate <= bitrateTable[i]) {
            return i;
        }
    }
    
    // Return the last entry in the table
    return i - 1;
}

- (UIWindow *)activeWindow {
    UIWindow *window = self.view.window ?: ((AppDelegate *)[UIApplication sharedApplication].delegate).window;
    if (window == nil) {
        for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]]) {
                UIWindowScene *windowScene = (UIWindowScene*)scene;
                window = windowScene.keyWindow ?: windowScene.windows.firstObject;
                if (window != nil) {
                    break;
                }
            }
        }
    }
    return window;
}

- (BOOL)updateDisplayResolutions {
    UIWindow *window = [self activeWindow];
    if (window == nil) {
        return NO;
    }

    CGSize windowSize = window.bounds.size;
    UIEdgeInsets safeInsets = window.safeAreaInsets;
    CGFloat nativeScale = (window.windowScene.screen ?: window.screen).nativeScale;
    if (CGSizeEqualToSize(windowSize, _lastWindowSize) &&
        UIEdgeInsetsEqualToEdgeInsets(safeInsets, _lastWindowSafeAreaInsets) &&
        nativeScale == _lastWindowNativeScale) {
        return NO;
    }

    _lastWindowSize = windowSize;
    _lastWindowSafeAreaInsets = safeInsets;
    _lastWindowNativeScale = nativeScale;

    _resolutionTable[RESOLUTION_TABLE_SAFE_AREA_INDEX] = [Utils getDisplayResolutionForWindow:window safeArea:YES];
    _resolutionTable[RESOLUTION_TABLE_FULL_INDEX] = [Utils getDisplayResolutionForWindow:window safeArea:NO];
    return YES;
}

- (void)refreshDisplayResolutions {
    NSInteger selectedResolution = [self.resolutionSelector selectedSegmentIndex];
    BOOL lastSegmentSelected = selectedResolution + 1 == [self.resolutionSelector numberOfSegments];
    if ([self updateDisplayResolutions] && !lastSegmentSelected &&
        (selectedResolution == RESOLUTION_TABLE_SAFE_AREA_INDEX || selectedResolution == RESOLUTION_TABLE_FULL_INDEX)) {
        [self updateResolutionDisplayViewText];
    }
}

- (void)updateContentContainerMetrics {
    if (_contentContainer == nil || _contentWidthConstraint == nil || _contentLeadingConstraint == nil) {
        return;
    }

    CGFloat viewWidth = self.scrollView.bounds.size.width;
    if (viewWidth <= 0) {
        return;
    }

    CGFloat revealWidth = viewWidth;
    if (self.revealViewController != nil && self.revealViewController.rearViewRevealWidth > 0) {
        revealWidth = MIN(viewWidth, self.revealViewController.rearViewRevealWidth);
    }

    CGFloat leftSafe = self.view.safeAreaInsets.left;
    CGFloat horizontalPadding = 16.0;
    CGFloat leading = leftSafe + horizontalPadding;
    CGFloat targetWidth = MAX(220.0, revealWidth - leading - horizontalPadding);

    if (fabs(_contentLeadingConstraint.constant - leading) > 0.5) {
        _contentLeadingConstraint.constant = leading;
    }
    if (fabs(_contentWidthConstraint.constant - targetWidth) > 0.5) {
        _contentWidthConstraint.constant = targetWidth;
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self updateContentContainerMetrics];
    [self refreshDisplayResolutions];
}

- (void)viewSafeAreaInsetsDidChange {
    [super viewSafeAreaInsetsDidChange];
    [self updateContentContainerMetrics];
    [self refreshDisplayResolutions];
}

- (BOOL)isCustomResolution:(CGSize)res {
    if (res.width <= 0 || res.height <= 0) {
        return NO;
    }

    for (int i = 0; i < RESOLUTION_TABLE_SAFE_AREA_INDEX; i++) {
        if (res.width == _resolutionTable[i].width && res.height == _resolutionTable[i].height) {
            return NO;
        }
    }
    
    return YES;
}

- (BOOL)isLegacyDisplayResolution:(CGSize)res safeArea:(BOOL)safeArea {
    UIWindow *window = [self activeWindow];
    CGFloat width = window.frame.size.width;
    if (safeArea) {
        width -= window.safeAreaInsets.left + window.safeAreaInsets.right;
    }
    return window != nil &&
        (NSInteger)res.width == (NSInteger)(width * window.screen.scale) &&
        (NSInteger)res.height == (NSInteger)(window.frame.size.height * window.screen.scale);
}

#pragma mark - Localization & Layout Setup

- (void)localizeExistingSegments {
    if (self.resolutionSelector.numberOfSegments >= 7) {
        [self.resolutionSelector setTitle:MLString(@"settings.resolution.safe_area", @"Safe Area") forSegmentAtIndex:4];
        [self.resolutionSelector setTitle:MLString(@"settings.resolution.full", @"Full") forSegmentAtIndex:5];
        [self.resolutionSelector setTitle:MLString(@"settings.resolution.custom", @"Custom") forSegmentAtIndex:6];
    }

    if (self.videoScalingSelector.numberOfSegments >= 3) {
        [self.videoScalingSelector setTitle:MLString(@"settings.video_scaling.fit", @"Fit") forSegmentAtIndex:0];
        [self.videoScalingSelector setTitle:MLString(@"settings.video_scaling.fill", @"Fill") forSegmentAtIndex:1];
        [self.videoScalingSelector setTitle:MLString(@"settings.video_scaling.stretch", @"Stretch") forSegmentAtIndex:2];
    }

    if (self.touchModeSelector.numberOfSegments >= 2) {
        [self.touchModeSelector setTitle:MLString(@"settings.touch_mode.trackpad", @"Trackpad") forSegmentAtIndex:0];
        [self.touchModeSelector setTitle:MLString(@"settings.touch_mode.touchscreen", @"Direct Touch") forSegmentAtIndex:1];
    }

    if (self.onscreenControlSelector.numberOfSegments >= 4) {
        [self.onscreenControlSelector setTitle:MLString(@"settings.osc.off", @"Off") forSegmentAtIndex:0];
        [self.onscreenControlSelector setTitle:MLString(@"settings.osc.auto", @"Auto") forSegmentAtIndex:1];
        [self.onscreenControlSelector setTitle:MLString(@"settings.osc.simple", @"Simple") forSegmentAtIndex:2];
        [self.onscreenControlSelector setTitle:MLString(@"settings.osc.full", @"Full") forSegmentAtIndex:3];
    }

    NSString *offTitle = MLString(@"common.no", @"Off");
    NSString *onTitle = MLString(@"common.yes", @"On");
    NSArray<UISegmentedControl *> *yesNoControls = @[
        self.optimizeSettingsSelector,
        self.swapABXYButtonsSelector,
        self.audioOnPCSelector,
        self.statsOverlaySelector,
    ];
    for (UISegmentedControl *ctrl in yesNoControls) {
        if (ctrl.numberOfSegments >= 2) {
            [ctrl setTitle:offTitle forSegmentAtIndex:0];
            [ctrl setTitle:onTitle forSegmentAtIndex:1];
        }
    }

    if (self.hdrSelector.isEnabled && self.hdrSelector.numberOfSegments >= 2) {
        [self.hdrSelector setTitle:offTitle forSegmentAtIndex:0];
        [self.hdrSelector setTitle:onTitle forSegmentAtIndex:1];
    }

    if (self.multiControllerSelector.numberOfSegments >= 2) {
        [self.multiControllerSelector setTitle:MLString(@"settings.multi_controller.single", @"Single") forSegmentAtIndex:0];
        [self.multiControllerSelector setTitle:MLString(@"settings.multi_controller.auto", @"Auto") forSegmentAtIndex:1];
    }

    if (self.codecSelector.numberOfSegments > 0) {
        [self.codecSelector setTitle:MLString(@"common.auto", @"Auto") forSegmentAtIndex:self.codecSelector.numberOfSegments - 1];
    }

    if (self.framePacingSelector.numberOfSegments >= 2) {
        [self.framePacingSelector setTitle:MLString(@"settings.frame_pacing.latency", @"Lowest Latency") forSegmentAtIndex:0];
        [self.framePacingSelector setTitle:MLString(@"settings.frame_pacing.smooth", @"Smoothest Video") forSegmentAtIndex:1];
    }
}

- (void)setupPointerControlsWithSettings:(TemporarySettings *)currentSettings {
    _mouseSensitivity = currentSettings.mouseSensitivity;
    _scrollSensitivity = currentSettings.scrollSensitivity;
    _remoteDesktopPointerMode = currentSettings.remoteDesktopPointerMode;

    _pointerModeSelector = [[UISegmentedControl alloc] initWithItems:@[
        MLString(@"settings.pointer_mode.relative", @"Relative"),
        MLString(@"settings.pointer_mode.remote_desktop", @"Native Desktop"),
    ]];
    _pointerModeSelector.selectedSegmentIndex = _remoteDesktopPointerMode ? 1 : 0;
    [_pointerModeSelector addTarget:self action:@selector(pointerModeChanged) forControlEvents:UIControlEventValueChanged];
    [self styleSegmentedControl:_pointerModeSelector compactFont:NO];

    _pointerModeHintLabel = [[UILabel alloc] init];
    _pointerModeHintLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _pointerModeHintLabel.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightRegular];
    _pointerModeHintLabel.textColor = [self mlSecondaryTextColor];
    _pointerModeHintLabel.numberOfLines = 0;

    _mouseSensitivityValueBadge = [self makeBadgeLabel];
    _mouseSensitivitySlider = [[UISlider alloc] init];
    _mouseSensitivitySlider.minimumValue = 0.5f;
    _mouseSensitivitySlider.maximumValue = 5.0f;
    _mouseSensitivitySlider.value = _mouseSensitivity;
    [_mouseSensitivitySlider addTarget:self action:@selector(mouseSensitivitySliderMoved) forControlEvents:UIControlEventValueChanged];
    [self styleSlider:_mouseSensitivitySlider];

    _scrollSensitivityValueBadge = [self makeBadgeLabel];
    _scrollSensitivitySlider = [[UISlider alloc] init];
    _scrollSensitivitySlider.minimumValue = 0.2f;
    _scrollSensitivitySlider.maximumValue = 3.0f;
    _scrollSensitivitySlider.value = _scrollSensitivity;
    [_scrollSensitivitySlider addTarget:self action:@selector(scrollSensitivitySliderMoved) forControlEvents:UIControlEventValueChanged];
    [self styleSlider:_scrollSensitivitySlider];

    [self updatePointerModeHint];
    [self updatePointerValueBadges];
}

- (void)setupModernResolutionDisplayView {
    for (UIView *subview in [self.resolutionDisplayView.subviews copy]) {
        [subview removeFromSuperview];
    }
    self.resolutionDisplayView.translatesAutoresizingMaskIntoConstraints = NO;
    self.resolutionDisplayView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.05];
    self.resolutionDisplayView.layer.cornerRadius = 10.0;
    self.resolutionDisplayView.layer.cornerCurve = kCACornerCurveContinuous;
    self.resolutionDisplayView.layer.borderWidth = 0.5;
    self.resolutionDisplayView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.08].CGColor;
    self.resolutionDisplayView.clipsToBounds = YES;

    _resolutionPrefixLabel = [[UILabel alloc] init];
    _resolutionPrefixLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _resolutionPrefixLabel.text = MLString(@"settings.resolution.recommend_prefix", @"Host Resolution");
    _resolutionPrefixLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightRegular];
    _resolutionPrefixLabel.textColor = [self mlSecondaryTextColor];

    _resolutionValueLabel = [[UILabel alloc] init];
    _resolutionValueLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _resolutionValueLabel.font = [UIFont monospacedDigitSystemFontOfSize:13.0 weight:UIFontWeightSemibold];
    _resolutionValueLabel.textColor = [self mlAccentTextColor];
    _resolutionValueLabel.textAlignment = NSTextAlignmentRight;

    [self.resolutionDisplayView addSubview:_resolutionPrefixLabel];
    [self.resolutionDisplayView addSubview:_resolutionValueLabel];

    [NSLayoutConstraint activateConstraints:@[
        [self.resolutionDisplayView.heightAnchor constraintEqualToConstant:36.0],
        [_resolutionPrefixLabel.leadingAnchor constraintEqualToAnchor:self.resolutionDisplayView.leadingAnchor constant:12.0],
        [_resolutionPrefixLabel.centerYAnchor constraintEqualToAnchor:self.resolutionDisplayView.centerYAnchor],
        [_resolutionValueLabel.trailingAnchor constraintEqualToAnchor:self.resolutionDisplayView.trailingAnchor constant:-12.0],
        [_resolutionValueLabel.centerYAnchor constraintEqualToAnchor:self.resolutionDisplayView.centerYAnchor],
        [_resolutionPrefixLabel.trailingAnchor constraintLessThanOrEqualToAnchor:_resolutionValueLabel.leadingAnchor constant:-8.0],
    ]];
}

- (void)buildModernSettingsLayout {
    self.view.backgroundColor = [self mlCanvasBackgroundColor];
    self.scrollView.backgroundColor = [self mlCanvasBackgroundColor];
    self.scrollView.alwaysBounceVertical = YES;
    self.scrollView.showsHorizontalScrollIndicator = NO;
    self.scrollView.indicatorStyle = UIScrollViewIndicatorStyleWhite;

    // Detach old storyboard subviews while retaining strong IBOutlet references
    for (UIView *subview in [self.scrollView.subviews copy]) {
        [subview removeFromSuperview];
    }

    // Style all existing controls uniformly
    [self styleSegmentedControl:self.resolutionSelector compactFont:YES];
    [self styleSegmentedControl:self.framerateSelector compactFont:NO];
    [self styleSegmentedControl:self.videoScalingSelector compactFont:NO];
    [self styleSegmentedControl:self.touchModeSelector compactFont:NO];
    [self styleSegmentedControl:self.onscreenControlSelector compactFont:NO];
    [self styleSegmentedControl:self.optimizeSettingsSelector compactFont:NO];
    [self styleSegmentedControl:self.multiControllerSelector compactFont:NO];
    [self styleSegmentedControl:self.swapABXYButtonsSelector compactFont:NO];
    [self styleSegmentedControl:self.audioOnPCSelector compactFont:NO];
    [self styleSegmentedControl:self.codecSelector compactFont:NO];
    [self styleSegmentedControl:self.hdrSelector compactFont:NO];
    [self styleSegmentedControl:self.framePacingSelector compactFont:NO];
    [self styleSegmentedControl:self.statsOverlaySelector compactFont:NO];
    [self styleSlider:self.bitrateSlider];

    _bitrateValueBadge = [self makeBadgeLabel];
    [self setupModernResolutionDisplayView];

    _contentContainer = [[UIView alloc] init];
    _contentContainer.translatesAutoresizingMaskIntoConstraints = NO;
    [self.scrollView addSubview:_contentContainer];

    UIStackView *rootStack = [[UIStackView alloc] init];
    rootStack.translatesAutoresizingMaskIntoConstraints = NO;
    rootStack.axis = UILayoutConstraintAxisVertical;
    rootStack.spacing = 12.0;
    [_contentContainer addSubview:rootStack];

    // Header
    UIStackView *headerStack = [[UIStackView alloc] init];
    headerStack.axis = UILayoutConstraintAxisVertical;
    headerStack.spacing = 4.0;

    UILabel *titleLabel = [[UILabel alloc] init];
    titleLabel.text = MLString(@"settings.title", @"Settings");
    titleLabel.font = [UIFont systemFontOfSize:26.0 weight:UIFontWeightBold];
    titleLabel.textColor = [UIColor whiteColor];

    UILabel *subtitleLabel = [[UILabel alloc] init];
    subtitleLabel.text = MLString(@"settings.subtitle", @"Moonlight Remote Desktop Edition");
    subtitleLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightMedium];
    subtitleLabel.textColor = [self mlAccentTextColor];

    [headerStack addArrangedSubview:titleLabel];
    [headerStack addArrangedSubview:subtitleLabel];
    [rootStack addArrangedSubview:headerStack];
    [rootStack setCustomSpacing:18.0 afterView:headerStack];

    // Section 1: Trackpad & Mouse (highlighted at top for Magic Keyboard remote desktop)
    [rootStack addArrangedSubview:[self makeSectionHeaderWithTitle:MLString(@"settings.section.pointer", @"Trackpad & Mouse")
                                                        symbolName:@"cursorarrow.motionlines"]];
    UIStackView *pointerStack = nil;
    UIView *pointerCard = [self makeCardWithStack:&pointerStack];
    pointerCard.layer.borderColor = [[self mlAccentColor] colorWithAlphaComponent:0.35].CGColor;
    [pointerStack addArrangedSubview:[self makeControlBlockWithTitle:MLString(@"settings.pointer_mode", @"External Pointer Mode")
                                                             control:_pointerModeSelector
                                                               badge:nil]];
    [pointerStack addArrangedSubview:_pointerModeHintLabel];
    [pointerStack addArrangedSubview:[self makeDivider]];
    [pointerStack addArrangedSubview:[self makeControlBlockWithTitle:MLString(@"settings.mouse_sensitivity", @"Trackpad / Mouse Sensitivity")
                                                             control:_mouseSensitivitySlider
                                                               badge:_mouseSensitivityValueBadge]];
    [pointerStack addArrangedSubview:[self makeDivider]];
    [pointerStack addArrangedSubview:[self makeControlBlockWithTitle:MLString(@"settings.scroll_sensitivity", @"Two-Finger Scroll Speed")
                                                             control:_scrollSensitivitySlider
                                                               badge:_scrollSensitivityValueBadge]];
    [rootStack addArrangedSubview:pointerCard];
    [rootStack setCustomSpacing:20.0 afterView:pointerCard];

    // Section 2: Video & Display
    [rootStack addArrangedSubview:[self makeSectionHeaderWithTitle:MLString(@"settings.section.video", @"Video & Display")
                                                        symbolName:@"display"]];
    UIStackView *videoStack = nil;
    UIView *videoCard = [self makeCardWithStack:&videoStack];
    [videoStack addArrangedSubview:[self makeControlBlockWithTitle:MLString(@"settings.resolution", @"Resolution")
                                                           control:self.resolutionSelector
                                                             badge:nil]];
    [videoStack addArrangedSubview:self.resolutionDisplayView];
    [videoStack addArrangedSubview:[self makeDivider]];
    [videoStack addArrangedSubview:[self makeControlBlockWithTitle:MLString(@"settings.framerate", @"Frame Rate")
                                                           control:self.framerateSelector
                                                             badge:nil]];
    [videoStack addArrangedSubview:[self makeDivider]];
    [videoStack addArrangedSubview:[self makeControlBlockWithTitle:MLString(@"settings.bitrate", @"Video Bitrate")
                                                           control:self.bitrateSlider
                                                             badge:_bitrateValueBadge]];
    [videoStack addArrangedSubview:[self makeDivider]];
    [videoStack addArrangedSubview:[self makeControlBlockWithTitle:MLString(@"settings.video_scaling", @"Video Scaling")
                                                           control:self.videoScalingSelector
                                                             badge:nil]];
    [videoStack addArrangedSubview:[self makeDivider]];
    [videoStack addArrangedSubview:[self makeControlBlockWithTitle:MLString(@"settings.codec", @"Preferred Codec")
                                                           control:self.codecSelector
                                                             badge:nil]];
    [videoStack addArrangedSubview:[self makeDivider]];
    [videoStack addArrangedSubview:[self makeControlBlockWithTitle:MLString(@"settings.hdr", @"HDR (Beta)")
                                                           control:self.hdrSelector
                                                             badge:nil]];
    [videoStack addArrangedSubview:[self makeDivider]];
    [videoStack addArrangedSubview:[self makeControlBlockWithTitle:MLString(@"settings.frame_pacing", @"Frame Pacing")
                                                           control:self.framePacingSelector
                                                             badge:nil]];
    [rootStack addArrangedSubview:videoCard];
    [rootStack setCustomSpacing:20.0 afterView:videoCard];

    // Section 3: Touch & Controller
    [rootStack addArrangedSubview:[self makeSectionHeaderWithTitle:MLString(@"settings.section.input", @"Touch & Controller")
                                                        symbolName:@"gamecontroller"]];
    UIStackView *inputStack = nil;
    UIView *inputCard = [self makeCardWithStack:&inputStack];
    [inputStack addArrangedSubview:[self makeControlBlockWithTitle:MLString(@"settings.touch_mode", @"Touchscreen Mode")
                                                           control:self.touchModeSelector
                                                             badge:nil]];
    [inputStack addArrangedSubview:[self makeDivider]];
    [inputStack addArrangedSubview:[self makeControlBlockWithTitle:MLString(@"settings.osc", @"On-Screen Controls")
                                                           control:self.onscreenControlSelector
                                                             badge:nil]];
    [inputStack addArrangedSubview:[self makeDivider]];
    [inputStack addArrangedSubview:[self makeControlBlockWithTitle:MLString(@"settings.multi_controller", @"Multi-Controller Mode")
                                                           control:self.multiControllerSelector
                                                             badge:nil]];
    [inputStack addArrangedSubview:[self makeDivider]];
    [inputStack addArrangedSubview:[self makeControlBlockWithTitle:MLString(@"settings.swap_abxy", @"Swap A/B and X/Y Buttons")
                                                           control:self.swapABXYButtonsSelector
                                                             badge:nil]];
    [rootStack addArrangedSubview:inputCard];
    [rootStack setCustomSpacing:20.0 afterView:inputCard];

    // Section 4: Audio & Advanced
    [rootStack addArrangedSubview:[self makeSectionHeaderWithTitle:MLString(@"settings.section.advanced", @"Audio & Advanced")
                                                        symbolName:@"slider.horizontal.3"]];
    UIStackView *advancedStack = nil;
    UIView *advancedCard = [self makeCardWithStack:&advancedStack];
    [advancedStack addArrangedSubview:[self makeControlBlockWithTitle:MLString(@"settings.audio_on_pc", @"Play Audio on Host")
                                                              control:self.audioOnPCSelector
                                                                badge:nil]];
    [advancedStack addArrangedSubview:[self makeDivider]];
    [advancedStack addArrangedSubview:[self makeControlBlockWithTitle:MLString(@"settings.optimize_games", @"Optimize Game Settings")
                                                              control:self.optimizeSettingsSelector
                                                                badge:nil]];
    [advancedStack addArrangedSubview:[self makeDivider]];
    [advancedStack addArrangedSubview:[self makeControlBlockWithTitle:MLString(@"settings.stats_overlay", @"Statistics Overlay")
                                                              control:self.statsOverlaySelector
                                                                badge:nil]];
    [rootStack addArrangedSubview:advancedCard];

    _contentLeadingConstraint = [_contentContainer.leadingAnchor constraintEqualToAnchor:self.scrollView.contentLayoutGuide.leadingAnchor constant:16.0];
    _contentWidthConstraint = [_contentContainer.widthAnchor constraintEqualToConstant:440.0];

    [NSLayoutConstraint activateConstraints:@[
        [_contentContainer.topAnchor constraintEqualToAnchor:self.scrollView.contentLayoutGuide.topAnchor constant:20.0],
        [_contentContainer.bottomAnchor constraintEqualToAnchor:self.scrollView.contentLayoutGuide.bottomAnchor constant:-32.0],
        _contentLeadingConstraint,
        [_contentContainer.trailingAnchor constraintEqualToAnchor:self.scrollView.contentLayoutGuide.trailingAnchor constant:-16.0],
        _contentWidthConstraint,

        [rootStack.topAnchor constraintEqualToAnchor:_contentContainer.topAnchor],
        [rootStack.bottomAnchor constraintEqualToAnchor:_contentContainer.bottomAnchor],
        [rootStack.leadingAnchor constraintEqualToAnchor:_contentContainer.leadingAnchor],
        [rootStack.trailingAnchor constraintEqualToAnchor:_contentContainer.trailingAnchor],
    ]];
}

#pragma mark - Lifecycle

- (void)viewDidLoad {
    [super viewDidLoad];

    // Always run settings in dark mode because we want the light fonts
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    
    DataManager* dataMan = [[DataManager alloc] init];
    TemporarySettings* currentSettings = [dataMan getSettings];
    
    // Ensure we pick a bitrate that falls exactly onto a slider notch
    _bitrate = bitrateTable[[self getSliderValueForBitrate:[currentSettings.bitrate intValue]]];

    UITapGestureRecognizer *resolutionDisplayViewTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(resolutionDisplayViewTapped:)];
    [self.resolutionDisplayView addGestureRecognizer:resolutionDisplayViewTap];
    
    _resolutionTable[0] = CGSizeMake(640, 360);
    _resolutionTable[1] = CGSizeMake(1280, 720);
    _resolutionTable[2] = CGSizeMake(1920, 1080);
    _resolutionTable[3] = CGSizeMake(3840, 2160);
    [self updateDisplayResolutions]; // safe area and full screen

    CGSize savedRes = CGSizeMake([currentSettings.width integerValue], [currentSettings.height integerValue]);

    BOOL legacyFull = (currentSettings.resolutionMode == RESOLUTION_MODE_FIXED) && [self isCustomResolution:savedRes] && [self isLegacyDisplayResolution:savedRes safeArea:NO];
    BOOL legacySafeArea = (currentSettings.resolutionMode == RESOLUTION_MODE_FIXED) && [self isCustomResolution:savedRes] && !legacyFull && [self isLegacyDisplayResolution:savedRes safeArea:YES];

    if (currentSettings.resolutionMode == RESOLUTION_MODE_FIXED && [self isCustomResolution:savedRes] && !legacyFull && !legacySafeArea) {
        _resolutionTable[RESOLUTION_TABLE_CUSTOM_INDEX] = savedRes;
    }
    else {
        _resolutionTable[RESOLUTION_TABLE_CUSTOM_INDEX] = CGSizeMake(0, 0);
    }
    
    NSInteger framerate;
    switch ([currentSettings.framerate integerValue]) {
        case 30:
            framerate = 0;
            break;
        default:
        case 60:
            framerate = 1;
            break;
        case 120:
            framerate = 2;
            break;
    }

    NSInteger resolution = 1;
    if (currentSettings.resolutionMode == RESOLUTION_MODE_SAFE_AREA || legacySafeArea) {
        resolution = RESOLUTION_TABLE_SAFE_AREA_INDEX;
    }
    else if (currentSettings.resolutionMode == RESOLUTION_MODE_FULL || legacyFull) {
        resolution = RESOLUTION_TABLE_FULL_INDEX;
    }
    else if ([self isCustomResolution:_resolutionTable[RESOLUTION_TABLE_CUSTOM_INDEX]]) {
        resolution = RESOLUTION_TABLE_CUSTOM_INDEX;
    }
    else {
        for (int i = 0; i < RESOLUTION_TABLE_SAFE_AREA_INDEX; i++) {
            if ((int) _resolutionTable[i].height == [currentSettings.height intValue]
                && (int) _resolutionTable[i].width == [currentSettings.width intValue]) {
                resolution = i;
                break;
            }
        }
    }

    UIWindow *window = [self activeWindow];
    UIScreen *screen = window.windowScene.screen ?: window.screen ?: [UIScreen mainScreen];
    if (screen.maximumFramesPerSecond <= 62) {
        [self.framerateSelector removeSegmentAtIndex:2 animated:NO];
        if (framerate >= 2) {
            framerate = 1;
        }
    }

    if (!VTIsHardwareDecodeSupported(kCMVideoCodecType_AV1)) {
        [self.codecSelector removeSegmentAtIndex:2 animated:NO];
    }
    if (!VTIsHardwareDecodeSupported(kCMVideoCodecType_HEVC)) {
        [self.codecSelector removeSegmentAtIndex:1 animated:NO];
        [self.resolutionSelector setEnabled:NO forSegmentAtIndex:3];
    }
    switch (currentSettings.preferredCodec) {
        case CODEC_PREF_AUTO:
            [self.codecSelector setSelectedSegmentIndex:self.codecSelector.numberOfSegments - 1];
            break;
            
        case CODEC_PREF_AV1:
            [self.codecSelector setSelectedSegmentIndex:2];
            break;
            
        case CODEC_PREF_HEVC:
            [self.codecSelector setSelectedSegmentIndex:1];
            break;
            
        case CODEC_PREF_H264:
            [self.codecSelector setSelectedSegmentIndex:0];
            break;
    }
    
    if (!VTIsHardwareDecodeSupported(kCMVideoCodecType_HEVC) || !(AVPlayer.availableHDRModes & AVPlayerHDRModeHDR10)) {
        [self.hdrSelector removeAllSegments];
        [self.hdrSelector insertSegmentWithTitle:MLString(@"settings.hdr.unsupported", @"Unsupported on this device") atIndex:0 animated:NO];
        [self.hdrSelector setEnabled:NO];
    }
    else {
        [self.hdrSelector setSelectedSegmentIndex:currentSettings.enableHdr ? 1 : 0];
    }

    [self localizeExistingSegments];
    [self setupPointerControlsWithSettings:currentSettings];
    [self buildModernSettingsLayout];
    
    [self.videoScalingSelector setSelectedSegmentIndex:currentSettings.videoScalingMode];
    [self.touchModeSelector setSelectedSegmentIndex:currentSettings.absoluteTouchMode ? 1 : 0];
    [self.touchModeSelector addTarget:self action:@selector(touchModeChanged) forControlEvents:UIControlEventValueChanged];
    [self.statsOverlaySelector setSelectedSegmentIndex:currentSettings.statsOverlay ? 1 : 0];
    [self.optimizeSettingsSelector setSelectedSegmentIndex:currentSettings.optimizeGames ? 1 : 0];
    [self.framePacingSelector setSelectedSegmentIndex:currentSettings.useFramePacing ? 1 : 0];
    [self.multiControllerSelector setSelectedSegmentIndex:currentSettings.multiController ? 1 : 0];
    [self.swapABXYButtonsSelector setSelectedSegmentIndex:currentSettings.swapABXYButtons ? 1 : 0];
    [self.audioOnPCSelector setSelectedSegmentIndex:currentSettings.playAudioOnPC ? 1 : 0];
    NSInteger onscreenControls = [currentSettings.onscreenControls integerValue];
    _lastSelectedResolutionIndex = resolution;
    [self.resolutionSelector setSelectedSegmentIndex:resolution];
    [self.resolutionSelector addTarget:self action:@selector(newResolutionChosen) forControlEvents:UIControlEventValueChanged];
    [self.framerateSelector setSelectedSegmentIndex:framerate];
    [self.framerateSelector addTarget:self action:@selector(updateBitrate) forControlEvents:UIControlEventValueChanged];
    [self.onscreenControlSelector setSelectedSegmentIndex:onscreenControls];
    [self.onscreenControlSelector setEnabled:!currentSettings.absoluteTouchMode];
    [self.bitrateSlider setMinimumValue:0];
    [self.bitrateSlider setMaximumValue:(sizeof(bitrateTable) / sizeof(*bitrateTable)) - 1];
    [self.bitrateSlider setValue:[self getSliderValueForBitrate:_bitrate] animated:YES];
    [self.bitrateSlider addTarget:self action:@selector(bitrateSliderMoved) forControlEvents:UIControlEventValueChanged];
    [self updateBitrateText];
    [self updateResolutionDisplayViewText];
}

#pragma mark - Pointer & Trackpad Actions

- (void)pointerModeChanged {
    _remoteDesktopPointerMode = (_pointerModeSelector.selectedSegmentIndex == 1);
    [self updatePointerModeHint];
    [self persistPointerSettings];
}

- (void)mouseSensitivitySliderMoved {
    float snapped = roundf(_mouseSensitivitySlider.value * 10.0f) / 10.0f;
    _mouseSensitivity = fminf(fmaxf(snapped, 0.5f), 5.0f);
    _mouseSensitivitySlider.value = _mouseSensitivity;
    [self updatePointerValueBadges];
    [self persistPointerSettings];
}

- (void)scrollSensitivitySliderMoved {
    float snapped = roundf(_scrollSensitivitySlider.value * 10.0f) / 10.0f;
    _scrollSensitivity = fminf(fmaxf(snapped, 0.2f), 3.0f);
    _scrollSensitivitySlider.value = _scrollSensitivity;
    [self updatePointerValueBadges];
    [self persistPointerSettings];
}

- (void)updatePointerModeHint {
    if (_remoteDesktopPointerMode) {
        _pointerModeHintLabel.text = MLString(@"settings.pointer_mode.hint_remote_desktop", @"Uses iPadOS native cursor position & acceleration curve for Mac remote desktop.");
    } else {
        _pointerModeHintLabel.text = MLString(@"settings.pointer_mode.hint_relative", @"Adjustable Magic Keyboard trackpad & mouse sensitivity using the slider below.");
    }
}

- (void)updatePointerValueBadges {
    _mouseSensitivityValueBadge.text = [NSString stringWithFormat:@"%.1fx", _mouseSensitivity];
    _scrollSensitivityValueBadge.text = [NSString stringWithFormat:@"%.1fx", _scrollSensitivity];
}

- (void)persistPointerSettings {
    DataManager *dataMan = [[DataManager alloc] init];
    [dataMan savePointerSettingsWithMouseSensitivity:_mouseSensitivity
                                   scrollSensitivity:_scrollSensitivity
                            remoteDesktopPointerMode:_remoteDesktopPointerMode];
}

#pragma mark - Existing Settings Actions

- (void) touchModeChanged {
    // Disable on-screen controls in absolute touch mode
    [self.onscreenControlSelector setEnabled:[self.touchModeSelector selectedSegmentIndex] == 0];
}

- (void) updateBitrate {
    NSInteger fps = [self getChosenFrameRate];
    NSInteger width = [self getChosenStreamWidth];
    NSInteger height = [self getChosenStreamHeight];
    NSInteger defaultBitrate;
    
    float frameRateFactor = (fps <= 60 ? fps : (sqrtf(fps / 60.f) * 60.f)) / 30.f;

    struct {
        NSInteger pixels;
        int factor;
    } resTable[] = {
        { 640 * 360, 1 },
        { 854 * 480, 2 },
        { 1280 * 720, 5 },
        { 1920 * 1080, 10 },
        { 2560 * 1440, 20 },
        { 3840 * 2160, 40 },
        { -1, -1 }
    };

    float resolutionFactor;
    NSInteger pixels = width * height;
    for (int i = 0;; i++) {
        if (pixels == resTable[i].pixels) {
            resolutionFactor = resTable[i].factor;
            break;
        }
        else if (pixels < resTable[i].pixels) {
            if (i == 0) {
                resolutionFactor = resTable[i].factor;
            }
            else {
                resolutionFactor = ((float)(pixels - resTable[i-1].pixels) / (resTable[i].pixels - resTable[i-1].pixels)) * (resTable[i].factor - resTable[i-1].factor) + resTable[i-1].factor;
            }
            break;
        }
        else if (resTable[i].pixels == -1) {
            resolutionFactor = resTable[i-1].factor;
            break;
        }
    }

    defaultBitrate = round(resolutionFactor * frameRateFactor) * 1000;
    _bitrate = MIN(defaultBitrate, 100000);
    [self.bitrateSlider setValue:[self getSliderValueForBitrate:_bitrate] animated:YES];
    
    [self updateBitrateText];
}

- (void) newResolutionChosen {
    BOOL lastSegmentSelected = [self.resolutionSelector selectedSegmentIndex] + 1 == [self.resolutionSelector numberOfSegments];
    if (lastSegmentSelected) {
        [self promptCustomResolutionDialog];
    }
    else {
        [self updateBitrate];
        [self updateResolutionDisplayViewText];
        _lastSelectedResolutionIndex = [self.resolutionSelector selectedSegmentIndex];
    }
}

- (void) promptCustomResolutionDialog {
    UIAlertController *alertController = [UIAlertController alertControllerWithTitle:MLString(@"settings.resolution.custom_title", @"Enter Custom Resolution")
                                                                             message:nil
                                                                      preferredStyle:UIAlertControllerStyleAlert];

    [alertController addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.placeholder = MLString(@"settings.resolution.width_placeholder", @"Video Width");
        textField.clearButtonMode = UITextFieldViewModeWhileEditing;
        textField.keyboardType = UIKeyboardTypeNumberPad;
        
        if (self->_resolutionTable[RESOLUTION_TABLE_CUSTOM_INDEX].width == 0) {
            textField.text = @"";
        }
        else {
            textField.text = [NSString stringWithFormat:@"%d", (int) self->_resolutionTable[RESOLUTION_TABLE_CUSTOM_INDEX].width];
        }
    }];

    [alertController addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.placeholder = MLString(@"settings.resolution.height_placeholder", @"Video Height");
        textField.clearButtonMode = UITextFieldViewModeWhileEditing;
        textField.keyboardType = UIKeyboardTypeNumberPad;
        
        if (self->_resolutionTable[RESOLUTION_TABLE_CUSTOM_INDEX].height == 0) {
            textField.text = @"";
        }
        else {
            textField.text = [NSString stringWithFormat:@"%d", (int) self->_resolutionTable[RESOLUTION_TABLE_CUSTOM_INDEX].height];
        }
    }];

    [alertController addAction:[UIAlertAction actionWithTitle:MLString(@"common.ok", @"OK") style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSArray * textfields = alertController.textFields;
        UITextField *widthField = textfields[0];
        UITextField *heightField = textfields[1];
        
        long width = [widthField.text integerValue];
        long height = [heightField.text integerValue];
        if (width <= 0 || height <= 0) {
            [self.resolutionSelector setSelectedSegmentIndex:self->_lastSelectedResolutionIndex];
            return;
        }
        
        int maxResolutionDimension = 4096;
        if (VTIsHardwareDecodeSupported(kCMVideoCodecType_HEVC)) {
            maxResolutionDimension = 8192;
        }
        
        width = MIN(width, maxResolutionDimension);
        height = MIN(height, maxResolutionDimension);
        width = MAX(width, 256);
        height = MAX(height, 256);
        width &= ~1;
        height &= ~1;

        self->_resolutionTable[RESOLUTION_TABLE_CUSTOM_INDEX] = CGSizeMake(width, height);
        [self updateBitrate];
        [self updateResolutionDisplayViewText];
        self->_lastSelectedResolutionIndex = [self.resolutionSelector selectedSegmentIndex];
        
        UIAlertController *infoAlert = [UIAlertController alertControllerWithTitle:MLString(@"settings.resolution.custom_selected_title", @"Custom Resolution Selected")
                                                                           message:MLString(@"settings.resolution.custom_selected_msg", @"Custom resolutions may need to be set manually on your host display.")
                                                                    preferredStyle:UIAlertControllerStyleAlert];
        [infoAlert addAction:[UIAlertAction actionWithTitle:MLString(@"common.ok", @"OK") style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:infoAlert animated:YES completion:nil];
    }]];

    [alertController addAction:[UIAlertAction actionWithTitle:MLString(@"common.cancel", @"Cancel") style:UIAlertActionStyleCancel handler:^(UIAlertAction *action) {
        [self.resolutionSelector setSelectedSegmentIndex:self->_lastSelectedResolutionIndex];
    }]];

    [self presentViewController:alertController animated:YES completion:nil];
}

- (void)resolutionDisplayViewTapped:(UITapGestureRecognizer *)sender {
    NSURL *url = [NSURL URLWithString:@"https://moonlight-stream.org/custom-resolution"];
    if ([[UIApplication sharedApplication] canOpenURL:url]) {
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    }
}

- (void) updateResolutionDisplayViewText {
    NSInteger width = [self getChosenStreamWidth];
    NSInteger height = [self getChosenStreamHeight];
    _resolutionValueLabel.text = [NSString stringWithFormat:@"%ld × %ld", (long)width, (long)height];
}

- (void) bitrateSliderMoved {
    int maxIndex = (int)(sizeof(bitrateTable) / sizeof(*bitrateTable)) - 1;
    int idx = (int)roundf(self.bitrateSlider.value);
    idx = MIN(MAX(idx, 0), maxIndex);
    _bitrate = bitrateTable[idx];
    [self updateBitrateText];
}

- (void) updateBitrateText {
    NSString *valueStr = [NSString stringWithFormat:@"%.1f Mbps", _bitrate / 1000.0];
    _bitrateValueBadge.text = valueStr;
    [self.bitrateLabel setText:valueStr];
}

- (NSInteger) getChosenFrameRate {
    switch ([self.framerateSelector selectedSegmentIndex]) {
        case 0:
            return 30;
        case 1:
            return 60;
        case 2:
            return 120;
        default:
            abort();
    }
}

- (uint32_t) getChosenCodecPreference {
    if (self.codecSelector.selectedSegmentIndex == self.codecSelector.numberOfSegments - 1) {
        return CODEC_PREF_AUTO;
    }
    else {
        switch (self.codecSelector.selectedSegmentIndex) {
            case 0:
                return CODEC_PREF_H264;
                
            case 1:
                return CODEC_PREF_HEVC;
                
            case 2:
                return CODEC_PREF_AV1;
                
            default:
                abort();
        }
    }
}

- (NSInteger) getChosenStreamHeight {
    BOOL lastSegmentSelected = [self.resolutionSelector selectedSegmentIndex] + 1 == [self.resolutionSelector numberOfSegments];
    if (lastSegmentSelected) {
        return _resolutionTable[RESOLUTION_TABLE_CUSTOM_INDEX].height;
    }

    return _resolutionTable[[self.resolutionSelector selectedSegmentIndex]].height;
}

- (NSInteger) getChosenStreamWidth {
    BOOL lastSegmentSelected = [self.resolutionSelector selectedSegmentIndex] + 1 == [self.resolutionSelector numberOfSegments];
    if (lastSegmentSelected) {
        return _resolutionTable[RESOLUTION_TABLE_CUSTOM_INDEX].width;
    }

    return _resolutionTable[[self.resolutionSelector selectedSegmentIndex]].width;
}

- (void) saveSettings {
    DataManager* dataMan = [[DataManager alloc] init];
    NSInteger framerate = [self getChosenFrameRate];
    NSInteger height = [self getChosenStreamHeight];
    NSInteger width = [self getChosenStreamWidth];

    ResolutionMode resolutionMode = RESOLUTION_MODE_FIXED;
    NSInteger selectedResolution = [self.resolutionSelector selectedSegmentIndex];
    BOOL lastSegmentSelected = selectedResolution + 1 == [self.resolutionSelector numberOfSegments];
    if (!lastSegmentSelected && selectedResolution == RESOLUTION_TABLE_SAFE_AREA_INDEX) {
        resolutionMode = RESOLUTION_MODE_SAFE_AREA;
    }
    else if (!lastSegmentSelected && selectedResolution == RESOLUTION_TABLE_FULL_INDEX) {
        resolutionMode = RESOLUTION_MODE_FULL;
    }

    NSInteger onscreenControls = [self.onscreenControlSelector selectedSegmentIndex];
    BOOL optimizeGames = [self.optimizeSettingsSelector selectedSegmentIndex] == 1;
    BOOL multiController = [self.multiControllerSelector selectedSegmentIndex] == 1;
    BOOL swapABXYButtons = [self.swapABXYButtonsSelector selectedSegmentIndex] == 1;
    BOOL audioOnPC = [self.audioOnPCSelector selectedSegmentIndex] == 1;
    uint32_t preferredCodec = [self getChosenCodecPreference];
    BOOL useFramePacing = [self.framePacingSelector selectedSegmentIndex] == 1;
    BOOL absoluteTouchMode = [self.touchModeSelector selectedSegmentIndex] == 1;
    BOOL statsOverlay = [self.statsOverlaySelector selectedSegmentIndex] == 1;
    BOOL enableHdr = [self.hdrSelector selectedSegmentIndex] == 1;
    uint32_t videoScalingMode = (uint32_t)[self.videoScalingSelector selectedSegmentIndex];
    [dataMan saveSettingsWithBitrate:_bitrate
                           framerate:framerate
                              height:height
                               width:width
                      resolutionMode:resolutionMode
                         audioConfig:2 // Stereo
                    onscreenControls:onscreenControls
                       optimizeGames:optimizeGames
                     multiController:multiController
                     swapABXYButtons:swapABXYButtons
                           audioOnPC:audioOnPC
                      preferredCodec:preferredCodec
                      useFramePacing:useFramePacing
                           enableHdr:enableHdr
                   absoluteTouchMode:absoluteTouchMode
                        statsOverlay:statsOverlay
                    videoScalingMode:videoScalingMode];

    [self persistPointerSettings];
}

- (void)didReceiveMemoryWarning {
    [super didReceiveMemoryWarning];
}

#pragma mark - Navigation

- (void)prepareForSegue:(UIStoryboardSegue *)segue sender:(id)sender {
}

@end
