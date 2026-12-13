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
    lblCustom.text = @"Nuevo número a mostrar";
    lblCustom.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [self.view addSubview:lblCustom];
    y += 26.0;

    UITextField *custom = [[UITextField alloc] initWithFrame:CGRectMake(pad, y, w, 44)];
    custom.borderStyle = UITextBorderStyleRoundedRect;
    custom.placeholder = @"+1 (419) 963-9086";
    custom.text = [[WAProfilePhoneManager shared] customPhone];
    custom.autocorrectionType = UITextAutocorrectionTypeNo;
    custom.spellCheckingType = UITextSpellCheckingTypeNo;
    [custom addTarget:self action:@selector(fieldChanged:) forControlEvents:UIControlEventEditingChanged];
    [custom addTarget:self action:@selector(fieldChanged:) forControlEvents:UIControlEventEditingDidEnd];
    [self.view addSubview:custom];
    self.customField = custom;
    y += 56.0;

    UILabel *lblTarget = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, w, 22)];
    lblTarget.text = @"Número original a reemplazar (opcional)";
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
    lblSw.text = @"Activar cambio visual";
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

@implementation WAProfilePhoneManager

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

- (NSString *)replacePhoneInText:(NSString *)text {
    if (![self isEnabled]) return text;
    if (![text isKindOfClass:[NSString class]] || text.length == 0) return text;
    NSString *replacement = [self customPhone];
    if (replacement.length == 0) return text;

    NSString *target = [self targetPhone];
    if (target.length > 0) {
        if ([text containsString:target]) {
            return [text stringByReplacingOccurrencesOfString:target withString:replacement];
        }
        return text;
    }

    NSError *err = nil;
    NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:@"\\+?\\d[\\d\\s\\-\\(\\)]{6,}\\d" options:0 error:&err];
    if (!re || err) return text;
    NSRange range = NSMakeRange(0, text.length);
    if ([re numberOfMatchesInString:text options:0 range:range] == 0) return text;
    return [re stringByReplacingMatchesInString:text options:0 range:range withTemplate:replacement];
}

- (NSAttributedString *)replacePhoneInAttributedText:(NSAttributedString *)attrText {
    if (![self isEnabled] || ![attrText isKindOfClass:[NSAttributedString class]] || attrText.length == 0) {
        return attrText;
    }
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

static void (*orig_vc_viewDidAppear)(id, SEL, BOOL);
static void new_vc_viewDidAppear(id self, SEL _cmd, BOOL animated) {
    orig_vc_viewDidAppear(self, _cmd, animated);
    if (![self isKindOfClass:[UIViewController class]]) return;
    UIViewController *vc = (UIViewController *)self;
    NSString *cls = NSStringFromClass([vc class]);
    if ([cls containsString:@"Profile"] || [cls containsString:@"Setting"] || [cls containsString:@"Account"]) {
        BOOL exists = NO;
        for (UIBarButtonItem *item in vc.navigationItem.rightBarButtonItems) {
            if (item.tag == 9201) { exists = YES; break; }
        }
        if (!exists) {
            UIBarButtonItem *btn = [[UIBarButtonItem alloc] initWithTitle:@"Tel"
                                                                    style:UIBarButtonItemStylePlain
                                                                   target:[WAProfilePhoneManager shared]
                                                                   action:@selector(handleTelButton:)];
            btn.tag = 9201;
            objc_setAssociatedObject(btn, "vc", vc, OBJC_ASSOCIATION_ASSIGN);
            NSMutableArray *items = [vc.navigationItem.rightBarButtonItems mutableCopy] ?: [NSMutableArray array];
            [items addObject:btn];
            vc.navigationItem.rightBarButtonItems = items;
        }
    }
}

@interface WAProfilePhoneManager (NavAction)
- (void)handleTelButton:(UIBarButtonItem *)sender;
@end

@implementation WAProfilePhoneManager (NavAction)
- (void)handleTelButton:(UIBarButtonItem *)sender {
    UIViewController *vc = objc_getAssociatedObject(sender, "vc");
    [self openEditorFrom:vc];
}
@end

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

    Method mVC = class_getInstanceMethod([UIViewController class], @selector(viewDidAppear:));
    if (mVC) {
        orig_vc_viewDidAppear = (void *)method_getImplementation(mVC);
        method_setImplementation(mVC, (IMP)new_vc_viewDidAppear);
    }
}
