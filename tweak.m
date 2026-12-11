#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <PhotosUI/PhotosUI.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

static NSString *kKeyOpacidadFondo = @"FondoWA_opacidadFondo";
static NSString *kKeyOverlay = @"FondoWA_overlay";
static NSString *kKeyCellAlpha = @"FondoWA_cellAlpha";
static NSString *kKeyBlur = @"FondoWA_blur";
static NSString *kKeyBrillo = @"FondoWA_brillo";
static NSString *kKeyVelocidad = @"FondoWA_velocidad";
static NSString *kKeyModo = @"FondoWA_modo";
static NSString *kKeyMostrarChats = @"FondoWA_mostrarChats";
static NSString *kKeyMostrarCalls = @"FondoWA_mostrarCalls";
static NSString *kKeyMostrarStatus = @"FondoWA_mostrarStatus";
static NSString *kKeyMostrarArchivados = @"FondoWA_mostrarArchivados";

// MARK: - Liquid Glass Helpers
static UIView *GlassCard(CGRect frame) {
    UIView *card = [[UIView alloc] initWithFrame:frame];
    card.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.10];
    card.layer.cornerRadius = 18;
    card.layer.borderWidth = 0.6;
    card.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.22].CGColor;
    card.clipsToBounds = YES;
    UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial]];
    blur.frame = card.bounds;
    blur.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    blur.alpha = 0.65;
    blur.userInteractionEnabled = NO;
    [card insertSubview:blur atIndex:0];
    return card;
}
static UIButton *GlassButton(CGRect frame, NSString *title, UIColor *tint) {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = frame;
    [b setTitle:title forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    b.tintColor = tint;
    b.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.10];
    b.layer.cornerRadius = 14;
    b.layer.borderWidth = 0.6;
    b.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.25].CGColor;
    b.clipsToBounds = YES;
    return b;
}

@interface FondoManager : NSObject <UIImagePickerControllerDelegate, UINavigationControllerDelegate, UIDocumentPickerDelegate>
+ (instancetype)shared;
- (void)mostrarPanelDesde:(UIViewController *)vc;
- (void)aplicarFondoEn:(UIViewController *)vc;
- (void)aplicarEnTodos;
- (UIImage *)fondoActual;
- (void)reiniciarAjustes;
@property (nonatomic, strong) UIImage *imagenCache;
@property (nonatomic, strong) NSArray *gifFrames;
@property (nonatomic, assign) NSTimeInterval gifDuracion;
- (float)val:(NSString *)k def:(float)d;
- (void)setVal:(NSString *)k v:(float)v;
- (void)guardarData:(NSData *)data;
- (NSString *)rutaGuardada;
- (void)actualizarEnTiempoReal;
- (void)limpiarNegroEnVista:(UIView *)view;
- (void)arreglarTabBar:(UITabBar *)tabBar;
@end

@interface FondoSettingsVC : UIViewController <UIImagePickerControllerDelegate, UINavigationControllerDelegate, UIDocumentPickerDelegate>
@end

@implementation FondoSettingsVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Fondo de Pantalla";
    UIImage *bg = [[FondoManager shared] fondoActual];
    UIImageView *bgView = [[UIImageView alloc] initWithFrame:self.view.bounds];
    bgView.image = bg; bgView.contentMode = UIViewContentModeScaleAspectFill; bgView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:bgView];
    UIVisualEffectView *blurBG = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark]];
    blurBG.frame = self.view.bounds; blurBG.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:blurBG];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Cerrar" style:UIBarButtonItemStyleDone target:self action:@selector(cerrar)];
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:scroll];
    FondoManager *m = [FondoManager shared];
    __block CGFloat y = 16;
    CGFloat w = self.view.bounds.size.width;
    CGFloat pad = 16;
    CGFloat cw = w - pad*2;
    void (^label)(NSString *) = ^(NSString *t){
        UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(pad+4, y, cw-8, 22)];
        l.text = t; l.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold]; l.textColor = [UIColor whiteColor]; [scroll addSubview:l]; y += 28;
    };
    void (^sliderGlass)(NSString *, float, float, float, NSString *) = ^(NSString *key, float min, float max, float def, NSString *desc){
        UIView *card = GlassCard(CGRectMake(pad, y, cw, 74));
        [scroll addSubview:card];
        UILabel *d = [[UILabel alloc] initWithFrame:CGRectMake(14, 8, cw-28, 16)];
        d.text = desc; d.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium]; d.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.75];
        [card addSubview:d];
        UISlider *s = [[UISlider alloc] initWithFrame:CGRectMake(14, 32, cw-28, 30)];
        s.minimumValue = min; s.maximumValue = max; s.value = [m val:key def:def];
        s.minimumTrackTintColor = [UIColor systemGreenColor];
        s.maximumTrackTintColor = [[UIColor whiteColor] colorWithAlphaComponent:0.25];
        s.thumbTintColor = [UIColor whiteColor];
        objc_setAssociatedObject(s, @"key", key, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [s addTarget:m action:@selector(sliderCambio:) forControlEvents:UIControlEventValueChanged];
        [s addTarget:m action:@selector(sliderCambio:) forControlEvents:UIControlEventTouchUpInside];
        [card addSubview:s];
        [scroll addSubview:card]; y += 84;
    };
    UIView *topCard = GlassCard(CGRectMake(pad, y, cw, 126));
    [scroll addSubview:topCard];
    UILabel *tit = [[UILabel alloc] initWithFrame:CGRectMake(14, 12, cw-28, 22)];
    tit.text = @"Fondo actual"; tit.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold]; tit.textColor = [UIColor whiteColor]; [topCard addSubview:tit];
    UILabel *sub = [[UILabel alloc] initWithFrame:CGRectMake(14, 36, cw-28, 18)];
    sub.text = @"Se aplica solo en listas. No afecta los chats."; sub.font = [UIFont systemFontOfSize:12]; sub.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.7]; [topCard addSubview:sub];
    UIButton *bAdd = GlassButton(CGRectMake(14, 68, cw-28, 44), @"Seleccionar fondo", [UIColor whiteColor]);
    [bAdd addTarget:self action:@selector(tapAgregar) forControlEvents:UIControlEventTouchUpInside];
    [topCard addSubview:bAdd]; y += 140;
    UIButton *bDel = GlassButton(CGRectMake(pad, y, cw, 48), @"Eliminar fondo", [UIColor systemRedColor]);
    [bDel addTarget:self action:@selector(tapBorrar) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:bDel]; y += 60;
    label(@"Apariencia");
    sliderGlass(kKeyOpacidadFondo, 0.2, 1.0, 1.0, @"Opacidad del fondo");
    sliderGlass(kKeyOverlay, 0.0, 0.8, 0.0, @"Oscurecimiento");
    sliderGlass(kKeyCellAlpha, 0.0, 1.0, 0.0, @"Transparencia de las celdas");
    sliderGlass(kKeyBlur, 0.0, 1.0, 0.0, @"Desenfoque");
    sliderGlass(kKeyBrillo, 0.5, 1.5, 1.0, @"Brillo del fondo");
    sliderGlass(kKeyVelocidad, 0.5, 2.0, 1.0, @"Velocidad de animacion");
    label(@"Modo de ajuste");
    UIView *segCard = GlassCard(CGRectMake(pad, y, cw, 56));
    [scroll addSubview:segCard];
    UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:@[@"Completo", @"Llenar", @"Estirar"]];
    seg.frame = CGRectMake(12, 12, cw-24, 32);
    seg.selectedSegmentIndex = (NSInteger)[m val:kKeyModo def:0];
    seg.selectedSegmentTintColor = [[UIColor whiteColor] colorWithAlphaComponent:0.25];
    [seg setTitleTextAttributes:@{NSForegroundColorAttributeName:[UIColor whiteColor]} forState:UIControlStateNormal];
    [seg addTarget:m action:@selector(modoCambio:) forControlEvents:UIControlEventValueChanged];
    [segCard addSubview:seg]; y += 68;
    label(@"Mostrar fondo en");
    NSArray *toggles = @[@[@"Lista de chats", kKeyMostrarChats], @[@"Lista de llamadas", kKeyMostrarCalls], @[@"Estados", kKeyMostrarStatus], @[@"Archivados", kKeyMostrarArchivados]];
    for (NSArray *t in toggles) {
        UIView *card = GlassCard(CGRectMake(pad, y, cw, 52));
        [scroll addSubview:card];
        UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(14, 15, 200, 22)]; l.text = t[0]; l.textColor = [UIColor whiteColor]; l.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium]; [card addSubview:l];
        UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(cw-66, 10, 50, 30)];
        sw.on = [m val:t[1] def:1.0] > 0.5;
        sw.onTintColor = [UIColor systemGreenColor];
        objc_setAssociatedObject(sw, @"key", t[1], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [sw addTarget:m action:@selector(switchCambio:) forControlEvents:UIControlEventValueChanged];
        [card addSubview:sw]; y += 62;
    }
    UIButton *bReset = GlassButton(CGRectMake(pad, y, cw, 48), @"Restablecer ajustes", [UIColor systemOrangeColor]);
    [bReset addTarget:self action:@selector(tapReiniciar) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:bReset]; y += 60;
    scroll.contentSize = CGSizeMake(w, y+40);
}
- (void)cerrar { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)tapAgregar {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Seleccionar fondo" message:@"Formatos compatibles: JPG, PNG, GIF, HEIC." preferredStyle:UIAlertControllerStyleActionSheet];
    [a addAction:[UIAlertAction actionWithTitle:@"Galeria" style:UIAlertActionStyleDefault handler:^(UIAlertAction *_) {
        UIImagePickerController *p = [UIImagePickerController new]; p.delegate = self; p.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
        [self presentViewController:p animated:YES completion:nil];
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Archivos" style:UIAlertActionStyleDefault handler:^(UIAlertAction *_) {
        NSArray *types = @[UTTypeImage, UTTypeJPEG, UTTypePNG, UTTypeGIF, UTTypeHEIC];
        UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:types];
        picker.delegate = self; picker.allowsMultipleSelection = NO;
        [self presentViewController:picker animated:YES completion:nil];
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    if (a.popoverPresentationController) { a.popoverPresentationController.sourceView = self.view; a.popoverPresentationController.sourceRect = CGRectMake(self.view.bounds.size.width/2, 100, 1, 1); }
    [self presentViewController:a animated:YES completion:nil];
}
- (void)tapBorrar {
    FondoManager *m = [FondoManager shared];
    [[NSFileManager defaultManager] removeItemAtPath:[m rutaGuardada] error:nil];
    m.imagenCache = nil; m.gifFrames = nil;
    [m aplicarEnTodos];
    UIAlertController *ok = [UIAlertController alertControllerWithTitle:@"Fondo eliminado" message:@"Se elimino el fondo personalizado." preferredStyle:UIAlertControllerStyleAlert];
    [ok addAction:[UIAlertAction actionWithTitle:@"Aceptar" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:ok animated:YES completion:nil];
}
- (void)tapReiniciar {
    [[FondoManager shared] reiniciarAjustes];
    UIAlertController *ok = [UIAlertController alertControllerWithTitle:@"Ajustes restablecidos" message:@"Se volvieron a los valores predeterminados." preferredStyle:UIAlertControllerStyleAlert];
    [ok addAction:[UIAlertAction actionWithTitle:@"Aceptar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *_) { [self dismissViewControllerAnimated:YES completion:nil]; }]];
    [self presentViewController:ok animated:YES completion:nil];
}
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary<NSString *,id> *)info {
    NSData *data = nil;
    if (info[UIImagePickerControllerImageURL]) data = [NSData dataWithContentsOfURL:info[UIImagePickerControllerImageURL]];
    if (!data) { UIImage *img = info[UIImagePickerControllerOriginalImage]; if (img) data = UIImageJPEGRepresentation(img, 0.95); }
    [picker dismissViewControllerAnimated:YES completion:^{
        if (data) [[FondoManager shared] guardarData:data];
        UIAlertController *ok = [UIAlertController alertControllerWithTitle:@"Fondo aplicado" message:@"El fondo se aplico en las listas." preferredStyle:UIAlertControllerStyleAlert];
        [ok addAction:[UIAlertAction actionWithTitle:@"Aceptar" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:ok animated:YES completion:nil];
    }];
}
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker { [picker dismissViewControllerAnimated:YES completion:nil]; }
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject; if (!url) return;
    [url startAccessingSecurityScopedResource];
    NSData *d = [NSData dataWithContentsOfURL:url];
    [url stopAccessingSecurityScopedResource];
    [controller dismissViewControllerAnimated:YES completion:^{ if (d) [[FondoManager shared] guardarData:d]; }];
}
@end

@implementation FondoManager
+ (instancetype)shared { static FondoManager *s; static dispatch_once_t once; dispatch_once(&once, ^{ s = [FondoManager new]; }); return s; }
- (NSString *)rutaGuardada {
    NSArray *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    return [docs[0] stringByAppendingPathComponent:@"fondo_custom.dat"];
}
- (float)val:(NSString *)k def:(float)d { NSNumber *n = [[NSUserDefaults standardUserDefaults] objectForKey:k]; return n ? n.floatValue : d; }
- (void)setVal:(NSString *)k v:(float)v { [[NSUserDefaults standardUserDefaults] setFloat:v forKey:k]; [[NSUserDefaults standardUserDefaults] synchronize]; [self actualizarEnTiempoReal]; }

// FIX V14: Actualiza en tiempo real SIN llamar a aplicarEnTodos (evita bucles y parpadeos/negros)
- (void)actualizarEnTiempoReal {
    float op = [self val:kKeyOpacidadFondo def:1.0];
    float ov = [self val:kKeyOverlay def:0.0];
    float cellA = [self val:kKeyCellAlpha def:0.0];
    float blurVal = [self val:kKeyBlur def:0.0];
    float vel = [self val:kKeyVelocidad def:1.0];
    NSInteger modo = (NSInteger)[self val:kKeyModo def:0];

    UIWindow *win = nil;
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]]) {
            UIWindowScene *ws = (UIWindowScene *)s;
            for (UIWindow *w in ws.windows) {
                if (w.isKeyWindow) { win = w; break; }
            }
            if (!win) win = ws.windows.firstObject;
            break;
        }
    }
    if (!win) return;

    NSMutableArray *cola = [NSMutableArray arrayWithObject:win];
    while (cola.count) {
        UIView *v = cola.firstObject;
        [cola removeObjectAtIndex:0];

        UIView *cont = [v viewWithTag:9999];
        if (cont) {
            UIImageView *mainIV = [cont viewWithTag:9997];
            for (UIView *sub in cont.subviews) {
                if ([sub isKindOfClass:[UIImageView class]]) {
                    UIImageView *iv = (UIImageView *)sub;
                    if (iv == mainIV) {
                        iv.alpha = op;
                        if (modo == 0) iv.contentMode = UIViewContentModeScaleAspectFit;
                        else if (modo == 1) iv.contentMode = UIViewContentModeScaleAspectFill;
                        else iv.contentMode = UIViewContentModeScaleToFill;
                        if (self.gifFrames.count > 1) {
                            iv.animationDuration = self.gifDuracion / MAX(vel, 0.1f);
                            if (!iv.isAnimating) [iv startAnimating];
                        }
                    } else {
                        // Fondo desenfocado auxiliar en modo Completo
                        iv.hidden = (modo != 0);
                    }
                } else if ([sub isKindOfClass:[UIVisualEffectView class]]) {
                    if (sub.tag == 9996) {
                        sub.alpha = blurVal * 0.7;
                        sub.hidden = (blurVal <= 0.01f);
                    } else {
                        // Blur auxiliar del modo Completo
                        sub.hidden = (modo != 0);
                    }
                }
            }
        }

        UIView *overlay = [v viewWithTag:9998];
        if (overlay) {
            overlay.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:ov];
        }

        if ([v isKindOfClass:[UITableView class]]) {
            UITableView *tv = (UITableView *)v;
            tv.backgroundColor = [UIColor clearColor];
            tv.backgroundView = nil;
            tv.separatorColor = [[UIColor whiteColor] colorWithAlphaComponent:0.10];
            for (UITableViewCell *c in tv.visibleCells) {
                c.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:cellA];
                c.contentView.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:cellA];
            }
        } else if ([v isKindOfClass:[UICollectionView class]]) {
            UICollectionView *cv = (UICollectionView *)v;
            cv.backgroundColor = [UIColor clearColor];
            cv.backgroundView = nil;
            for (UICollectionViewCell *c in cv.visibleCells) {
                c.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:cellA];
                c.contentView.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:cellA];
            }
        }

        [cola addObjectsFromArray:v.subviews];
    }
}

- (void)sliderCambio:(UISlider *)s { NSString *k = objc_getAssociatedObject(s, @"key"); [self setVal:k v:s.value]; }
- (void)modoCambio:(UISegmentedControl *)s { [self setVal:kKeyModo v:(float)s.selectedSegmentIndex]; }
- (void)switchCambio:(UISwitch *)sw { NSString *k = objc_getAssociatedObject(sw, @"key"); [self setVal:k v:sw.on ? 1.0 : 0.0]; }

- (void)reiniciarAjustes {
    [[NSUserDefaults standardUserDefaults] setFloat:1.0 forKey:kKeyOpacidadFondo];
    [[NSUserDefaults standardUserDefaults] setFloat:0.0 forKey:kKeyOverlay];
    [[NSUserDefaults standardUserDefaults] setFloat:0.0 forKey:kKeyCellAlpha];
    [[NSUserDefaults standardUserDefaults] setFloat:0.0 forKey:kKeyBlur];
    [[NSUserDefaults standardUserDefaults] setFloat:1.0 forKey:kKeyBrillo];
    [[NSUserDefaults standardUserDefaults] setFloat:1.0 forKey:kKeyVelocidad];
    [[NSUserDefaults standardUserDefaults] setFloat:0.0 forKey:kKeyModo];
    [[NSUserDefaults standardUserDefaults] setFloat:1.0 forKey:kKeyMostrarChats];
    [[NSUserDefaults standardUserDefaults] setFloat:1.0 forKey:kKeyMostrarCalls];
    [[NSUserDefaults standardUserDefaults] setFloat:1.0 forKey:kKeyMostrarStatus];
    [[NSUserDefaults standardUserDefaults] setFloat:1.0 forKey:kKeyMostrarArchivados];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [self aplicarEnTodos];
}

- (UIImage *)fondoActual {
    if (self.imagenCache) return self.imagenCache;
    NSData *data = [NSData dataWithContentsOfFile:[self rutaGuardada]];
    if (!data) return nil;
    [self decodificarData:data];
    return self.imagenCache;
}

- (void)decodificarData:(NSData *)data {
    self.gifFrames = nil;
    CGImageSourceRef src = CGImageSourceCreateWithData((__bridge CFDataRef)data, NULL);
    if (!src) { self.imagenCache = [UIImage imageWithData:data]; return; }
    size_t count = CGImageSourceGetCount(src);
    if (count <= 1) { CFRelease(src); self.imagenCache = [UIImage imageWithData:data]; return; }
    NSMutableArray *frames = [NSMutableArray array];
    NSTimeInterval total = 0;
    for (size_t i = 0; i < count; i++) {
        CGImageRef cg = CGImageSourceCreateImageAtIndex(src, i, NULL);
        if (cg) {
            [frames addObject:[UIImage imageWithCGImage:cg]]; CFRelease(cg);
            CFDictionaryRef props = CGImageSourceCopyPropertiesAtIndex(src, i, NULL);
            if (props) {
                NSDictionary *gif = (__bridge NSDictionary *)CFDictionaryGetValue(props, kCGImagePropertyGIFDictionary);
                NSNumber *delay = gif[(NSString *)kCGImagePropertyGIFDelayTime];
                total += delay ? delay.doubleValue : 0.1;
                CFRelease(props);
            } else total += 0.1;
        }
    }
    CFRelease(src);
    self.gifFrames = frames;
    self.gifDuracion = total > 0 ? total : 1.0;
    self.imagenCache = frames.firstObject;
}

- (void)guardarData:(NSData *)data {
    [data writeToFile:[self rutaGuardada] atomically:YES];
    self.imagenCache = nil; self.gifFrames = nil;
    [self decodificarData:data];
    [self aplicarEnTodos];
}

- (void)mostrarPanelDesde:(UIViewController *)vc {
    FondoSettingsVC *panel = [FondoSettingsVC new];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:panel];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [vc presentViewController:nav animated:YES completion:nil];
}

- (void)aplicarEnTodos {
    UIWindow *win = nil;
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]]) { win = ((UIWindowScene *)s).windows.firstObject; break; }
    }
    if (!win) return;
    UIViewController *root = win.rootViewController;
    if ([root isKindOfClass:[UITabBarController class]]) {
        [self arreglarTabBar:((UITabBarController *)root).tabBar];
        for (UIViewController *h in ((UITabBarController *)root).viewControllers) [self aplicarFondoEn:h];
    } else {
        [self aplicarFondoEn:root];
        if ([root isKindOfClass:[UINavigationController class]]) {
            for (UIViewController *h in ((UINavigationController *)root).viewControllers) [self aplicarFondoEn:h];
        }
    }
    UIViewController *presentado = root.presentedViewController;
    while (presentado) {
        [self aplicarFondoEn:presentado];
        if ([presentado isKindOfClass:[UINavigationController class]]) {
            for (UIViewController *h in ((UINavigationController *)presentado).viewControllers) [self aplicarFondoEn:h];
        }
        presentado = presentado.presentedViewController;
    }
}

// FIX V14: Evitar re-limpiar infinitamente las mismas subvistas y proteger el TabBar
- (void)limpiarNegroEnVista:(UIView *)view {
    if (!view) return;
    if ([view isKindOfClass:[UITabBar class]]) {
        [self arreglarTabBar:(UITabBar *)view];
        return;
    }
    if (view.tag == 9999 || view.tag == 9998 || view.tag == 9997 || view.tag == 9996 || view.tag == 7777) return;

    NSString *clsName = NSStringFromClass([view class]);
    BOOL esHosting = [clsName containsString:@"Hosting"] || [clsName containsString:@"Empty"] || [clsName containsString:@"Placeholder"] || [clsName containsString:@"Background"];
    if (esHosting) {
        view.backgroundColor = [UIColor clearColor];
        for (UIView *sub in [view.subviews copy]) [self limpiarNegroEnVista:sub];
        return;
    }

    if ([view isKindOfClass:[UISearchBar class]]) {
        UISearchBar *sb = (UISearchBar *)view;
        sb.backgroundImage = [UIImage new];
        sb.barTintColor = [UIColor clearColor];
        sb.backgroundColor = [UIColor clearColor];
        sb.translucent = YES;
        if (sb.searchTextField) {
            sb.searchTextField.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.12];
            sb.searchTextField.layer.cornerRadius = 12;
            sb.searchTextField.clipsToBounds = YES;
        }
        for (UIView *sub in [view.subviews copy]) [self limpiarNegroEnVista:sub];
        return;
    }

    if ([view isKindOfClass:[UILabel class]]) {
        UILabel *lbl = (UILabel *)view;
        NSString *txt = lbl.text ?: @"";
        if ([txt containsString:@"end-to-end"] || [txt containsString:@"personal messages"] || [txt containsString:@"encrypted"]) {
            lbl.backgroundColor = [UIColor clearColor];
            lbl.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.75];
            lbl.shadowColor = [UIColor blackColor];
            lbl.shadowOffset = CGSizeMake(0, 1);
            if (lbl.superview) lbl.superview.backgroundColor = [UIColor clearColor];
            return;
        }
        if (lbl.backgroundColor) {
            CGFloat r,g,b,a;
            if ([lbl.backgroundColor getRed:&r green:&g blue:&b alpha:&a]) {
                if (r < 0.1 && g < 0.1 && b < 0.1 && a > 0.8) lbl.backgroundColor = [UIColor clearColor];
            }
        }
        return;
    }

    if ([view isKindOfClass:[UICollectionViewCell class]]) {
        UICollectionViewCell *cell = (UICollectionViewCell *)view;
        float cellA = [self val:kKeyCellAlpha def:0.0];
        cell.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:cellA];
        cell.contentView.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:cellA];
        cell.backgroundView = nil;
        cell.selectedBackgroundView = nil;

        NSString *texto = @"";
        for (UIView *h in cell.contentView.subviews) {
            if ([h isKindOfClass:[UILabel class]]) {
                texto = ((UILabel *)h).text ?: @"";
                break;
            }
        }
        for (UIView *sub in [cell.contentView.subviews copy]) {
            if ([sub isKindOfClass:[UILabel class]] || [sub isKindOfClass:[UIImageView class]]) continue;
            if ([texto isEqualToString:@"Unread"]) {
                sub.backgroundColor = [[UIColor systemGreenColor] colorWithAlphaComponent:0.35];
                sub.layer.cornerRadius = 14; sub.clipsToBounds = YES;
            } else if ([texto isEqualToString:@"All"] || [texto isEqualToString:@"Favourites"] || [texto isEqualToString:@"Groups"] || [texto isEqualToString:@"+"]) {
                sub.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.14];
                sub.layer.cornerRadius = 14; sub.clipsToBounds = YES;
            } else {
                if (sub.backgroundColor) {
                    CGFloat r,g,b,a;
                    if ([sub.backgroundColor getRed:&r green:&g blue:&b alpha:&a]) {
                        if (r < 0.15 && g < 0.15 && b < 0.15) sub.backgroundColor = [UIColor clearColor];
                    }
                }
            }
            [self limpiarNegroEnVista:sub];
        }
        return;
    }

    if ([view isKindOfClass:[UITableViewCell class]]) {
        float cellA = [self val:kKeyCellAlpha def:0.0];
        UITableViewCell *cell = (UITableViewCell *)view;
        cell.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:cellA];
        cell.contentView.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:cellA];
        cell.backgroundView = nil;
        cell.selectedBackgroundView = nil;
        for (UIView *sub in [cell.contentView.subviews copy]) {
            if ([sub isKindOfClass:[UILabel class]]) {
                UILabel *l = (UILabel *)sub;
                if ([l.text isEqualToString:@"Archived"] || [l.text containsString:@"Archived"]) {
                    l.backgroundColor = [UIColor clearColor];
                    l.textColor = [UIColor whiteColor];
                }
            }
            [self limpiarNegroEnVista:sub];
        }
        for (UIView *sub in [view.subviews copy]) {
            if (sub != cell.contentView) [self limpiarNegroEnVista:sub];
        }
        return;
    }

    if ([view isKindOfClass:[UIButton class]]) {
        UIButton *btn = (UIButton *)view;
        NSString *titulo = [btn titleForState:UIControlStateNormal] ?: @"";
        if ([titulo isEqualToString:@"All"] || [titulo isEqualToString:@"Unread"] || [titulo isEqualToString:@"Favourites"] || [titulo isEqualToString:@"Groups"] || [titulo isEqualToString:@"+"]) {
            if (btn.isSelected || [titulo isEqualToString:@"Unread"] || [titulo isEqualToString:@"All"]) btn.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.20];
            else btn.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.12];
            btn.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.25].CGColor;
            btn.layer.borderWidth = 0.5;
            btn.layer.cornerRadius = 16;
            btn.clipsToBounds = YES;
        }
        return;
    }

    if ([view isKindOfClass:[UIImageView class]] || [view isKindOfClass:[UITextField class]]) return;

    if ([view isKindOfClass:[UIVisualEffectView class]]) {
        view.alpha = 0;
        return;
    }

    if ([view isKindOfClass:[UIView class]]) {
        UIColor *bg = view.backgroundColor;
        if (bg) {
            CGFloat r,g,b,a;
            if ([bg getRed:&r green:&g blue:&b alpha:&a]) {
                if (r < 0.15 && g < 0.15 && b < 0.15 && a > 0.8) view.backgroundColor = [UIColor clearColor];
            }
        } else {
            view.backgroundColor = [UIColor clearColor];
        }
        if ([view isKindOfClass:[UITableView class]]) {
            UITableView *tv = (UITableView *)view;
            tv.backgroundView = nil;
            tv.backgroundColor = [UIColor clearColor];
            tv.separatorColor = [[UIColor whiteColor] colorWithAlphaComponent:0.10];
            tv.tableFooterView.backgroundColor = [UIColor clearColor];
            tv.tableHeaderView.backgroundColor = [UIColor clearColor];
        }
        if ([view isKindOfClass:[UICollectionView class]]) {
            UICollectionView *cv = (UICollectionView *)view;
            cv.backgroundColor = [UIColor clearColor];
            cv.backgroundView = nil;
        }
    }

    for (UIView *sub in [view.subviews copy]) {
        if ([sub isKindOfClass:[UITabBar class]]) {
            [self arreglarTabBar:(UITabBar *)sub];
            continue;
        }
        [self limpiarNegroEnVista:sub];
    }
}

- (void)arreglarTabBar:(UITabBar *)tabBar {
    if (!tabBar) return;
    UIView *viejo = [tabBar viewWithTag:7777];
    if (viejo) [viejo removeFromSuperview];
    if (tabBar.superview) {
        UIView *dup = [tabBar.superview viewWithTag:7777];
        if (dup) [dup removeFromSuperview];
    }
    tabBar.backgroundImage = [UIImage new];
    tabBar.shadowImage = [UIImage new];
    tabBar.backgroundColor = [UIColor clearColor];
    tabBar.barTintColor = [UIColor clearColor];
    tabBar.translucent = YES;
    for (UIView *sub in tabBar.subviews) {
        if ([sub isKindOfClass:[UIImageView class]]) {
            sub.alpha = 0;
        }
    }
}

- (void)ponerFondoEnVista:(UIView *)view imagen:(UIImage *)img {
    [[view viewWithTag:9999] removeFromSuperview];
    [[view viewWithTag:9998] removeFromSuperview];
    float opacidad = [self val:kKeyOpacidadFondo def:1.0];
    float overlayA = [self val:kKeyOverlay def:0.0];
    float blur = [self val:kKeyBlur def:0.0];
    NSInteger modo = (NSInteger)[self val:kKeyModo def:0];
    float velocidad = [self val:kKeyVelocidad def:1.0];

    [self limpiarNegroEnVista:view];

    UIView *container = [[UIView alloc] initWithFrame:view.bounds];
    container.tag = 9999;
    container.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    container.clipsToBounds = YES;
    [view insertSubview:container atIndex:0];

    if (modo == 0) {
        UIImageView *back = [[UIImageView alloc] initWithFrame:container.bounds];
        back.image = img;
        back.contentMode = UIViewContentModeScaleAspectFill;
        back.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [container addSubview:back];

        UIVisualEffectView *blurV = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
        blurV.frame = container.bounds;
        blurV.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        blurV.alpha = 0.9;
        [container addSubview:blurV];
    }

    UIImageView *iv = [[UIImageView alloc] initWithFrame:container.bounds];
    iv.tag = 9997;
    iv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    iv.clipsToBounds = YES;
    if (modo == 0) iv.contentMode = UIViewContentModeScaleAspectFit;
    else if (modo == 1) iv.contentMode = UIViewContentModeScaleAspectFill;
    else iv.contentMode = UIViewContentModeScaleToFill;

    if (self.gifFrames.count > 1) {
        iv.animationImages = self.gifFrames;
        iv.animationDuration = self.gifDuracion / MAX(velocidad, 0.1f);
        iv.animationRepeatCount = 0;
        iv.image = self.gifFrames.firstObject;
        [iv startAnimating];
    } else {
        iv.image = img;
    }
    iv.alpha = opacidad;
    [container addSubview:iv];

    UIVisualEffectView *b = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
    b.tag = 9996;
    b.frame = container.bounds;
    b.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    b.alpha = blur * 0.7;
    b.hidden = (blur <= 0.01f);
    [container addSubview:b];

    UIView *overlay = [[UIView alloc] initWithFrame:view.bounds];
    overlay.tag = 9998;
    overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    overlay.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:overlayA];
    overlay.userInteractionEnabled = NO;
    [view insertSubview:overlay atIndex:1];
}

- (void)buscarTablaEn:(UIView *)view fondo:(UIImage *)fondo vc:(UIViewController *)vc {
    for (UIView *sub in view.subviews) {
        if ([sub isKindOfClass:[UITableView class]] || [sub isKindOfClass:[UICollectionView class]]) {
            [self ponerFondoEnVista:vc.view imagen:fondo];
            if (vc.navigationController) {
                vc.navigationController.navigationBar.backgroundColor = [UIColor clearColor];
                [vc.navigationController.navigationBar setBackgroundImage:[UIImage new] forBarMetrics:UIBarMetricsDefault];
                vc.navigationController.navigationBar.shadowImage = [UIImage new];
                vc.navigationController.navigationBar.translucent = YES;
            }
            return;
        }
        [self buscarTablaEn:sub fondo:fondo vc:vc];
    }
}

- (BOOL)esConversacion:(UIViewController *)vc {
    NSString *cls = NSStringFromClass([vc class]);
    if ([cls containsString:@"Conversation"] || [cls containsString:@"ChatDetail"] || [cls containsString:@"MessageDetail"] || [cls containsString:@"Thread"] || [cls containsString:@"ChatView"] || [cls containsString:@"MessagesView"]) return YES;
    for (UIView *sub in vc.view.subviews) {
        if ([sub isKindOfClass:[UITextView class]] || [sub isKindOfClass:[UITextField class]]) return YES;
    }
    return NO;
}

- (void)aplicarFondoEn:(UIViewController *)vc {
    if (!vc.view) return;
    if ([self esConversacion:vc]) {
        [[vc.view viewWithTag:9999] removeFromSuperview];
        [[vc.view viewWithTag:9998] removeFromSuperview];
        vc.view.backgroundColor = [UIColor systemBackgroundColor];
        return;
    }
    if ([vc isKindOfClass:[UITabBarController class]]) [self arreglarTabBar:((UITabBarController *)vc).tabBar];
    if (vc.tabBarController) [self arreglarTabBar:vc.tabBarController.tabBar];

    NSString *cls = NSStringFromClass([vc class]);
    BOOL esChats = [cls containsString:@"Chat"] || [cls containsString:@"Main"] || [cls containsString:@"List"] || [cls containsString:@"Tab"];
    BOOL esCalls = [cls containsString:@"Call"];
    BOOL esStatus = [cls containsString:@"Status"] || [cls containsString:@"Update"] || [cls containsString:@"Story"];
    BOOL esArchivados = [cls containsString:@"Archiv"] || [cls containsString:@"Archive"];

    if (esArchivados) {
        if ([self val:kKeyMostrarArchivados def:1.0] < 0.5 && [self val:kKeyMostrarChats def:1.0] < 0.5) return;
    } else {
        if (esChats && [self val:kKeyMostrarChats def:1.0] < 0.5) return;
        if (esCalls && [self val:kKeyMostrarCalls def:1.0] < 0.5) return;
        if (esStatus && [self val:kKeyMostrarStatus def:1.0] < 0.5) return;
    }
    if (!esChats && !esCalls && !esStatus && !esArchivados) return;

    UIImage *fondo = [self fondoActual];
    if (!fondo) {
        [[vc.view viewWithTag:9999] removeFromSuperview];
        [[vc.view viewWithTag:9998] removeFromSuperview];
        return;
    }
    if ([vc.view viewWithTag:9999]) {
        [self ponerFondoEnVista:vc.view imagen:fondo];
        return;
    }
    [self buscarTablaEn:vc.view fondo:fondo vc:vc];
    for (UIViewController *child in vc.childViewControllers) [self aplicarFondoEn:child];
}
@end

static void agregarBotonSiEsAjustes(UIViewController *vc) {
    NSString *cls = NSStringFromClass([vc class]);
    NSMutableArray *actuales = [vc.navigationItem.rightBarButtonItems mutableCopy] ?: [NSMutableArray array];
    BOOL yaTiene = NO;
    for (UIBarButtonItem *item in actuales) if (item.tag == 8888) yaTiene = YES;
    BOOL nombreEsAjustes = [cls containsString:@"Setting"] || [cls containsString:@"Settings"];
    BOOL esSubPantalla = [cls containsString:@"Event"] || [cls containsString:@"Theme"] || [cls containsString:@"Wallpaper"] || [cls containsString:@"ProfileEdit"] || [cls containsString:@"AccountInfo"] || [cls containsString:@"Privacy"] || [cls containsString:@"Notification"] || [cls containsString:@"Storage"] || [cls containsString:@"Help"] || [cls containsString:@"Chat"] || [cls containsString:@"Call"] || [cls containsString:@"Status"] || [cls containsString:@"Avatar"] || [cls containsString:@"Sticker"] || [cls containsString:@"Backup"];
    BOOL esRaiz = YES;
    if (vc.navigationController && vc.navigationController.viewControllers.count > 0) {
        if (vc.navigationController.viewControllers.firstObject != vc) esRaiz = NO;
    }
    BOOL debeTenerBoton = nombreEsAjustes && !esSubPantalla && esRaiz;
    if (!debeTenerBoton) {
        if (yaTiene) {
            NSMutableArray *filtrados = [NSMutableArray array];
            for (UIBarButtonItem *item in actuales) if (item.tag != 8888) [filtrados addObject:item];
            vc.navigationItem.rightBarButtonItems = filtrados;
        }
        return;
    }
    if (yaTiene) return;
    UIBarButtonItem *btn = [[UIBarButtonItem alloc] initWithTitle:@":c" style:UIBarButtonItemStylePlain target:[FondoManager shared] action:@selector(botonNavPresionado:)];
    btn.tag = 8888; btn.tintColor = [UIColor systemGreenColor];
    objc_setAssociatedObject(btn, @"vc", vc, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSMutableArray *items = [vc.navigationItem.rightBarButtonItems mutableCopy] ?: [NSMutableArray array];
    [items addObject:btn];
    vc.navigationItem.rightBarButtonItems = items;
    if ([vc.view viewWithTag:8889]) [[vc.view viewWithTag:8889] removeFromSuperview];
}

@interface FondoManager (Boton) - (void)botonNavPresionado:(UIBarButtonItem *)sender; @end
@implementation FondoManager (Boton)
- (void)botonNavPresionado:(UIBarButtonItem *)sender {
    UIViewController *vc = objc_getAssociatedObject(sender, @"vc");
    if (vc) [self mostrarPanelDesde:vc];
}
@end

static void (*orig_viewDidAppear)(id, SEL, BOOL);
static void new_viewDidAppear(id self, SEL _cmd, BOOL animated) {
    orig_viewDidAppear(self, _cmd, animated);
    if (![self isKindOfClass:[UIViewController class]]) return;
    UIViewController *vc = (UIViewController *)self;
    dispatch_async(dispatch_get_main_queue(), ^{
        agregarBotonSiEsAjustes(vc);
        [[FondoManager shared] aplicarFondoEn:vc];
        if ([vc isKindOfClass:[UITabBarController class]]) {
            for (UIViewController *h in ((UITabBarController *)vc).viewControllers) [[FondoManager shared] aplicarFondoEn:h];
        }
        if ([vc isKindOfClass:[UINavigationController class]]) {
            for (UIViewController *h in ((UINavigationController *)vc).viewControllers) [[FondoManager shared] aplicarFondoEn:h];
        }
    });
}

// FIX V14: Evitar reentrancia y bucles infinitos al hacer reloadData
static BOOL enLimpiezaReload = NO;
static void (*orig_tableReload)(id, SEL);
static void new_tableReload(id self, SEL _cmd) {
    orig_tableReload(self, _cmd);
    if (enLimpiezaReload) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (enLimpiezaReload) return;
        enLimpiezaReload = YES;
        if ([self isKindOfClass:[UITableView class]]) {
            UITableView *tv = (UITableView *)self;
            tv.backgroundColor = [UIColor clearColor];
            tv.backgroundView = nil;
            [[FondoManager shared] limpiarNegroEnVista:tv];
            if (tv.superview) [[FondoManager shared] limpiarNegroEnVista:tv.superview];
        }
        enLimpiezaReload = NO;
    });
}

static void (*orig_collReload)(id, SEL);
static void new_collReload(id self, SEL _cmd) {
    orig_collReload(self, _cmd);
    if (enLimpiezaReload) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (enLimpiezaReload) return;
        enLimpiezaReload = YES;
        if ([self isKindOfClass:[UICollectionView class]]) {
            UICollectionView *cv = (UICollectionView *)self;
            cv.backgroundColor = [UIColor clearColor];
            cv.backgroundView = nil;
            [[FondoManager shared] limpiarNegroEnVista:cv];
            if (cv.superview) [[FondoManager shared] limpiarNegroEnVista:cv.superview];
        }
        enLimpiezaReload = NO;
    });
}

__attribute__((constructor))
static void init() {
    Method m = class_getInstanceMethod([UIViewController class], @selector(viewDidAppear:));
    orig_viewDidAppear = (void *)method_getImplementation(m);
    method_setImplementation(m, (IMP)new_viewDidAppear);

    Method mt = class_getInstanceMethod([UITableView class], @selector(reloadData));
    orig_tableReload = (void *)method_getImplementation(mt);
    method_setImplementation(mt, (IMP)new_tableReload);

    Method mc = class_getInstanceMethod([UICollectionView class], @selector(reloadData));
    orig_collReload = (void *)method_getImplementation(mc);
    method_setImplementation(mc, (IMP)new_collReload);

    [[UITableViewCell appearance] setBackgroundColor:[UIColor clearColor]];
    [[UITableViewCell appearance] setBackgroundView:nil];
}
