#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

static NSString *const kPhoneCustomKey = @"WA_ProfilePhoneCustom";
static NSString *const kPhoneEnabledKey = @"WA_ProfilePhoneEnabled";
static NSString *const kPhoneTargetKey = @"WA_ProfilePhoneTarget";

@interface WAProfilePhoneManager : NSObject
+ (instancetype)shared;
- (BOOL)isEnabled;
- (void)setEnabled:(BOOL)enabled;
- (NSString *)customPhone;
- (void)setCustomPhone:(NSString *)phone;
- (NSString *)targetPhone;
- (void)setTargetPhone:(NSString *)phone;
- (BOOL)isOnOwnProfileContext;
- (void)setOnOwnProfileContext:(BOOL)active;
- (NSString *)replacePhoneInText:(NSString *)text;
- (NSAttributedString *)replacePhoneInAttributedText:(NSAttributedString *)attrText;
- (void)openEditorFrom:(UIViewController *)vc;
@end

@interface WAProfilePhoneEditorVC : UIViewController
@property (nonatomic, strong) UITextField *customField;
@property (nonatomic, strong) UITextField *targetField;
@property (nonatomic, strong) UISwitch *enableSwitch;
@property (nonatomic, strong) UILabel *previewLabel;
@end

@implementation WAProfilePhoneEditorVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Phone number (Profile)";
    self.view.backgroundColor = [UIColor systemBackgroundColor];

    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Guardar"
                                                                            style:UIBarButtonItemStylePlain
                                                                           target:self
                                                                           action:@selector(saveAction)];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Cerrar"
                                                                             style:UIBarButtonItemStyleDone
                                                                            target:self
                                                                            action:@selector(closeAction)];

    CGFloat pad = 16.0;
    CGFloat y = 96.0;
    CGFloat w = self.view.bounds.size.width - pad * 2.0;

    UILabel *lblCustom = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, w, 22)];
    lblCustom.text = @"Nuevo número a mostrar en tu perfil";
    lblCustom.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [self.view addSubview:lblCustom];
    y += 26.0;

    UITextField *custom = [[UITextField alloc] initWithFrame:CGRectMake(pad, y, w, 44)];
    custom.borderStyle = UITextBorderStyleRoundedRect;
    custom.placeholder = @"+506 8444 4444";
    custom.text = [[WAProfilePhoneManager shared] customPhone];
    custom.autocorrectionType = UITextAutocorrectionTypeNo;
    custom.spellCheckingType = UITextSpellCheckingTypeNo;
    [custom addTarget:self action:@selector(fieldChanged:) forControlEvents:UIControlEventEditingChanged];
    [custom addTarget:self action:@selector(fieldChanged:) forControlEvents:UIControlEventEditingDidEnd];
    [self.view addSubview:custom];
    self.customField = custom;
    y += 56.0;

    UILabel *lblTarget = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, w, 22)];
    lblTarget.text = @"Tu número original (opcional, recomendado)";
    lblTarget.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [self.view addSubview:lblTarget];
    y += 26.0;

    UITextField *target = [[UITextField alloc] initWithFrame:CGRectMake(pad, y, w, 44)];
    target.borderStyle = UITextBorderStyleRoundedRect;
    target.placeholder = @"+1 (419) 963-9086";
    target.text = [[WAProfilePhoneManager shared] targetPhone];
    target.autocorrectionType = UITextAutocorrectionTypeNo;
    target.spellCheckingType = UITextSpellCheckingTypeNo;
    [target addTarget:self action:@selector(targetChanged:) forControlEvents:UIControlEventEditingChanged];
    [target addTarget:self action:@selector(targetChanged:) forControlEvents:UIControlEventEditingDidEnd];
    [self.view addSubview:target];
    self.targetField = target;
    y += 58.0;

    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(self.view.bounds.size.width - pad - 51, y, 51, 31)];
    sw.on = [[WAProfilePhoneManager shared] isEnabled];
    [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:sw];
    self.enableSwitch = sw;

    UILabel *lblSw = [[UILabel alloc] initWithFrame:CGRectMake(pad, y + 4, w - 70, 24)];
    lblSw.text = @"Activar cambio solo en tu perfil";
    lblSw.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    [self.view addSubview:lblSw];
    y += 50.0;

    UILabel *prev = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, w, 44)];
    prev.font = [UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightMedium];
    prev.textColor = [UIColor systemGreenColor];
    prev.numberOfLines = 2;
    [self.view addSubview:prev];
    self.previewLabel = prev;
    [self updatePreview];
}

- (void)fieldChanged:(UITextField *)sender {
    [[WAProfilePhoneManager shared] setCustomPhone:sender.text ?: @""];
    [self updatePreview];
}

- (void)targetChanged:(UITextField *)sender {
    [[WAProfilePhoneManager shared] setTargetPhone:sender.text ?: @""];
}

- (void)switchChanged:(UISwitch *)sender {
    [[WAProfilePhoneManager shared] setEnabled:sender.isOn];
    [self updatePreview];
}

- (void)updatePreview {
    NSString *val = self.customField.text ?: @"";
    self.previewLabel.text = self.enableSwitch.isOn
        ? [NSString stringWithFormat:@"Phone number   %@ >", val.length > 0 ? val : @"(vacío)"]
        : @"Desactivado";
}

- (void)persistCurrentState {
    [self.view endEditing:YES];
    WAProfilePhoneManager *m = [WAProfilePhoneManager shared];
    [m setCustomPhone:self.customField.text ?: @""];
    [m setTargetPhone:self.targetField.text ?: @""];
    [m setEnabled:self.enableSwitch.isOn];
}

- (void)saveAction {
    [self persistCurrentState];
    [self closeAction];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self persistCurrentState];
}

- (void)closeAction {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end

@implementation WAProfilePhoneManager {
    BOOL _onOwnProfileContext;
}

+ (instancetype)shared {
    static WAProfilePhoneManager *s;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [WAProfilePhoneManager new]; });
    return s;
}

- (BOOL)isEnabled {
    return [[NSUserDefaults standardUserDefaults] boolForKey:kPhoneEnabledKey];
}

- (void)setEnabled:(BOOL)enabled {
    [[NSUserDefaults standardUserDefaults] setBool:enabled forKey:kPhoneEnabledKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (NSString *)customPhone {
    return [[NSUserDefaults standardUserDefaults] stringForKey:kPhoneCustomKey] ?: @"";
}

- (void)setCustomPhone:(NSString *)phone {
    [[NSUserDefaults standardUserDefaults] setObject:phone forKey:kPhoneCustomKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (NSString *)targetPhone {
    return [[NSUserDefaults standardUserDefaults] stringForKey:kPhoneTargetKey] ?: @"";
}

- (void)setTargetPhone:(NSString *)phone {
    [[NSUserDefaults standardUserDefaults] setObject:phone forKey:kPhoneTargetKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (BOOL)isOnOwnProfileContext {
    return _onOwnProfileContext;
}

- (void)setOnOwnProfileContext:(BOOL)active {
    _onOwnProfileContext = active;
}

- (NSString *)digitsOnly:(NSString *)str {
    if (![str isKindOfClass:[NSString class]] || str.length == 0) return @"";
    NSMutableString *out = [NSMutableString stringWithCapacity:str.length];
    for (NSUInteger i = 0; i < str.length; i++) {
        unichar c = [str characterAtIndex:i];
        if (c >= '0' && c <= '9') {
            [out appendFormat:@"%C", c];
        }
    }
    return out;
}

- (BOOL)isOwnProfileViewController:(UIViewController *)vc {
    if (![vc isKindOfClass:[UIViewController class]]) return NO;
    if ([vc isKindOfClass:[WAProfilePhoneEditorVC class]] || [vc isKindOfClass:[UINavigationController class]]) {
        return NO;
    }
    NSString *cls = NSStringFromClass([vc class]) ?: @"";
    NSString *title = vc.title ?: @"";

    // Excluye explícitamente pantallas de otros contactos, chats, grupos o info de terceros
    NSArray<NSString *> *otherKeywords = @[
        @"Contact", @"ChatInfo", @"GroupInfo", @"MessageInfo", @"CallInfo",
        @"Peer", @"Participant", @"Recipient", @"BusinessProfile"
    ];
    for (NSString *kw in otherKeywords) {
        if ([cls rangeOfString:kw options:NSCaseInsensitiveSearch].location != NSNotFound) {
            return NO;
        }
    }

    // Detecta pantallas del propio perfil o ajustes de cuenta
    BOOL clsMatchesOwn =
        ([cls rangeOfString:@"Profile" options:NSCaseInsensitiveSearch].location != NSNotFound) ||
        ([cls rangeOfString:@"Account" options:NSCaseInsensitiveSearch].location != NSNotFound) ||
        ([cls rangeOfString:@"Settings" options:NSCaseInsensitiveSearch].location != NSNotFound);

    BOOL titleMatchesOwn =
        ([title caseInsensitiveCompare:@"Profile"] == NSOrderedSame) ||
        ([title caseInsensitiveCompare:@"Perfil"] == NSOrderedSame) ||
        ([title caseInsensitiveCompare:@"Settings"] == NSOrderedSame) ||
        ([title caseInsensitiveCompare:@"Ajustes"] == NSOrderedSame) ||
        ([title caseInsensitiveCompare:@"Account"] == NSOrderedSame);

    return clsMatchesOwn || titleMatchesOwn;
}

- (NSString *)replacePhoneInText:(NSString *)text {
    if (![self isEnabled]) return text;
    if (![text isKindOfClass:[NSString class]] || text.length == 0) return text;

    // Nunca modifica números en perfiles de otras personas ni fuera del contexto del perfil propio
    if (![self isOnOwnProfileContext]) return text;

    NSString *replacement = [self customPhone];
    if (replacement.length == 0) return text;
    if ([text isEqualToString:replacement]) return text;

    NSString *trimmed = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([trimmed containsString:@":"] || [trimmed containsString:@"/"]) return text;

    NSString *target = [self targetPhone];
    if (target.length > 0) {
        if ([text containsString:target]) {
            return [text stringByReplacingOccurrencesOfString:target withString:replacement];
        }
        NSString *targetDigits = [self digitsOnly:target];
        if (targetDigits.length >= 7) {
            NSString *pattern = @"\\+?\\d[\\d\\s\\-\\(\\)]*\\d";
            NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:pattern options:0 error:nil];
            if (re) {
                NSMutableString *result = [text mutableCopy];
                NSArray<NSTextCheckingResult *> *matches = [re matchesInString:text options:0 range:NSMakeRange(0, text.length)];
                for (NSTextCheckingResult *m in [matches reverseObjectEnumerator]) {
                    NSString *sub = [text substringWithRange:m.range];
                    if ([[self digitsOnly:sub] isEqualToString:targetDigits]) {
                        [result replaceCharactersInRange:m.range withString:replacement];
                    }
                }
                return result;
            }
        }
        return text;
    }

    // Si no se indicó número original, solo sustituye cadenas completas que sean un número
    NSString *strictPhonePattern = @"^\\+?\\d[\\d\\s\\-\\(\\)]{6,}\\d$";
    NSRegularExpression *strictRe = [NSRegularExpression regularExpressionWithPattern:strictPhonePattern options:0 error:nil];
    if (strictRe && [strictRe numberOfMatchesInString:trimmed options:0 range:NSMakeRange(0, trimmed.length)] > 0) {
        return replacement;
    }

    return text;
}

- (NSAttributedString *)replacePhoneInAttributedText:(NSAttributedString *)attrText {
    if (![self isEnabled] || ![attrText isKindOfClass:[NSAttributedString class]] || attrText.length == 0) {
        return attrText;
    }
    if (![self isOnOwnProfileContext]) return attrText;

    NSString *plain = attrText.string;
    NSString *replaced = [self replacePhoneInText:plain];
    if ([replaced isEqualToString:plain]) return attrText;

    NSMutableAttributedString *mutable = [attrText mutableCopy];
    [mutable replaceCharactersInRange:NSMakeRange(0, mutable.length) withString:replaced];
    return mutable;
}

- (void)openEditorFrom:(UIViewController *)vc {
    UIViewController *top = vc;
    while (top.presentedViewController) {
        top = top.presentedViewController;
    }
    WAProfilePhoneEditorVC *editor = [WAProfilePhoneEditorVC new];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:editor];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [top presentViewController:nav animated:YES completion:nil];
}

- (void)handleHiddenTitleTap:(UITapGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateEnded) return;
    UIView *v = gesture.view;
    UIViewController *vc = objc_getAssociatedObject(v, "vc");
    [self openEditorFrom:vc];
}

- (void)attachHiddenTriggerToVC:(UIViewController *)vc {
    if (!vc.view || !vc.view.window) return;
    if ([vc.view viewWithTag:9401]) return;

    CGFloat w = vc.view.bounds.size.width;
    UIView *hotspot = [[UIView alloc] initWithFrame:CGRectMake(w - 64.0, 40.0, 56.0, 44.0)];
    hotspot.tag = 9401;
    hotspot.backgroundColor = [UIColor clearColor];
    hotspot.userInteractionEnabled = YES;
    hotspot.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleBottomMargin;

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleHiddenTitleTap:)];
    tap.numberOfTapsRequired = 1;
    [hotspot addGestureRecognizer:tap];
    objc_setAssociatedObject(hotspot, "vc", vc, OBJC_ASSOCIATION_ASSIGN);

    [vc.view addSubview:hotspot];
    [vc.view bringSubviewToFront:hotspot];
}

- (void)refreshLabelsInView:(UIView *)view {
    if (!view) return;
    if ([view isKindOfClass:[UILabel class]]) {
        UILabel *lbl = (UILabel *)view;
        if (lbl.attributedText && lbl.attributedText.length > 0) {
            NSAttributedString *updated = [self replacePhoneInAttributedText:lbl.attributedText];
            if (![updated isEqualToAttributedString:lbl.attributedText]) {
                lbl.attributedText = updated;
            }
        } else if (lbl.text && lbl.text.length > 0) {
            NSString *updated = [self replacePhoneInText:lbl.text];
            if (![updated isEqualToString:lbl.text]) {
                lbl.text = updated;
            }
        }
    }
    for (UIView *sub in view.subviews) {
        [self refreshLabelsInView:sub];
    }
}

@end

static void (*orig_setText)(id, SEL, NSString *);
static void new_setText(id self, SEL _cmd, NSString *text) {
    NSString *replaced = [[WAProfilePhoneManager shared] replacePhoneInText:text];
    orig_setText(self, _cmd, replaced);
}

static void (*orig_setAttributedText)(id, SEL, NSAttributedString *);
static void new_setAttributedText(id self, SEL _cmd, NSAttributedString *attrText) {
    NSAttributedString *replaced = [[WAProfilePhoneManager shared] replacePhoneInAttributedText:attrText];
    orig_setAttributedText(self, _cmd, replaced);
}

static void (*orig_viewWillAppear)(id, SEL, BOOL);
static void new_viewWillAppear(id self, SEL _cmd, BOOL animated) {
    orig_viewWillAppear(self, _cmd, animated);
    if (![self isKindOfClass:[UIViewController class]]) return;
    UIViewController *vc = (UIViewController *)self;
    if ([vc isKindOfClass:[WAProfilePhoneEditorVC class]] || [vc isKindOfClass:[UINavigationController class]]) return;

    BOOL isOwn = [[WAProfilePhoneManager shared] isOwnProfileViewController:vc];
    [[WAProfilePhoneManager shared] setOnOwnProfileContext:isOwn];
    if (isOwn && vc.view) {
        [[WAProfilePhoneManager shared] refreshLabelsInView:vc.view];
    }
}

static void (*orig_viewDidAppear)(id, SEL, BOOL);
static void new_viewDidAppear(id self, SEL _cmd, BOOL animated) {
    orig_viewDidAppear(self, _cmd, animated);
    if (![self isKindOfClass:[UIViewController class]]) return;
    UIViewController *vc = (UIViewController *)self;
    if ([vc isKindOfClass:[WAProfilePhoneEditorVC class]] || [vc isKindOfClass:[UINavigationController class]]) return;

    BOOL isOwn = [[WAProfilePhoneManager shared] isOwnProfileViewController:vc];
    [[WAProfilePhoneManager shared] setOnOwnProfileContext:isOwn];

    if (isOwn) {
        if (vc.view) {
            [[WAProfilePhoneManager shared] refreshLabelsInView:vc.view];
        }
        __weak UIViewController *weakVC = vc;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            if (!weakVC) return;
            [[WAProfilePhoneManager shared] setOnOwnProfileContext:YES];
            [[WAProfilePhoneManager shared] attachHiddenTriggerToVC:weakVC];
            [[WAProfilePhoneManager shared] refreshLabelsInView:weakVC.view];
        });
    }
}

__attribute__((constructor))
static void initWAProfilePhone(void) {
    Method mText = class_getInstanceMethod([UILabel class], @selector(setText:));
    if (mText) {
        orig_setText = (void *)method_getImplementation(mText);
        method_setImplementation(mText, (IMP)new_setText);
    }

    Method mAttr = class_getInstanceMethod([UILabel class], @selector(setAttributedText:));
    if (mAttr) {
        orig_setAttributedText = (void *)method_getImplementation(mAttr);
        method_setImplementation(mAttr, (IMP)new_setAttributedText);
    }

    Method mWill = class_getInstanceMethod([UIViewController class], @selector(viewWillAppear:));
    if (mWill) {
        orig_viewWillAppear = (void *)method_getImplementation(mWill);
        method_setImplementation(mWill, (IMP)new_viewWillAppear);
    }

    Method mVC = class_getInstanceMethod([UIViewController class], @selector(viewDidAppear:));
    if (mVC) {
        orig_viewDidAppear = (void *)method_getImplementation(mVC);
        method_setImplementation(mVC, (IMP)new_viewDidAppear);
    }
}
