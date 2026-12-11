#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <PhotosUI/PhotosUI.h>
#import <UniformTypeIdentifiers/UTCoreTypes.h>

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
@end

@interface FondoSettingsVC : UIViewController <UIImagePickerControllerDelegate, UINavigationControllerDelegate, UIDocumentPickerDelegate>
@end

@implementation FondoSettingsVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @":c  Fondo";
    self.view.backgroundColor = [UIColor systemBackgroundColor];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Cerrar" style:UIBarButtonItemStyleDone target:self action:@selector(cerrar)];
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:scroll];
    FondoManager *m = [FondoManager shared];
    __block CGFloat y = 20;
    CGFloat w = self.view.bounds.size.width;
    void (^label)(NSString *) = ^(NSString *t){
        UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(20, y, w-40, 22)];
        l.text = t; l.font = [UIFont boldSystemFontOfSize:15]; [scroll addSubview:l]; y += 28;
    };
    void (^slider)(NSString *, float, float, float) = ^(NSString *key, float min, float max, float def){
        UISlider *s = [[UISlider alloc] initWithFrame:CGRectMake(20, y, w-40, 30)];
        s.minimumValue = min; s.maximumValue = max; s.value = [m val:key def:def];
        objc_setAssociatedObject(s, @"key", key, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [s addTarget:m action:@selector(sliderCambio:) forControlEvents:UIControlEventValueChanged];
        [s addTarget:m action:@selector(sliderCambio:) forControlEvents:UIControlEventTouchUpInside];
        [scroll addSubview:s]; y += 44;
    };
    label(@"🖼️ Fondo");
    UIButton *bAdd = [UIButton buttonWithType:UIButtonTypeSystem];
    bAdd.frame = CGRectMake(20, y, w-40, 48);
    [bAdd setTitle:@"➕ Agregar fondo (Galería / Archivos)" forState:UIControlStateNormal];
    bAdd.backgroundColor = [[UIColor systemGreenColor] colorWithAlphaComponent:0.18]; bAdd.layer.cornerRadius = 12;
    [bAdd addTarget:self action:@selector(tapAgregar) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:bAdd]; y += 60;
    UIButton *bDel = [UIButton buttonWithType:UIButtonTypeSystem];
    bDel.frame = CGRectMake(20, y, w-40, 44);
    [bDel setTitle:@"🗑️ Borrar fondo" forState:UIControlStateNormal]; bDel.tintColor = [UIColor systemRedColor];
    bDel.backgroundColor = [[UIColor systemRedColor] colorWithAlphaComponent:0.12]; bDel.layer.cornerRadius = 12;
    [bDel addTarget:self action:@selector(tapBorrar) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:bDel]; y += 58;
    label(@"Transparencia del fondo");
    slider(kKeyOpacidadFondo, 0.2, 1.0, 1.0);
    label(@"Oscurecimiento (0 = sin negro, translúcido)");
    slider(kKeyOverlay, 0.0, 0.8, 0.0);
    label(@"Transparencia de los chats");
    slider(kKeyCellAlpha, 0.0, 1.0, 0.0);
    label(@"Desenfoque (Blur)");
    slider(kKeyBlur, 0.0, 1.0, 0.0);
    label(@"Brillo del fondo");
    slider(kKeyBrillo, 0.5, 1.5, 1.0);
    label(@"Velocidad del GIF");
    slider(kKeyVelocidad, 0.5, 2.0, 1.0);
    label(@"Modo de ajuste (GIF de PC)");
    UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:@[@"Completo", @"Llenar", @"Estirar"]];
    seg.frame = CGRectMake(20, y, w-40, 34);
    seg.selectedSegmentIndex = (NSInteger)[m val:kKeyModo def:0];
    [seg addTarget:m action:@selector(modoCambio:) forControlEvents:UIControlEventValueChanged];
    [scroll addSubview:seg]; y += 52;
    label(@"Mostrar en:");
    NSArray *toggles = @[@[@"Chats", kKeyMostrarChats], @[@"Llamadas", kKeyMostrarCalls], @[@"Estados", kKeyMostrarStatus]];
    for (NSArray *t in toggles) {
        UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(w-70, y, 50, 30)];
        sw.on = [m val:t[1] def:1.0] > 0.5;
        objc_setAssociatedObject(sw, @"key", t[1], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [sw addTarget:m action:@selector(switchCambio:) forControlEvents:UIControlEventValueChanged];
        [scroll addSubview:sw];
        UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(20, y, 200, 30)]; l.text = t[0]; [scroll addSubview:l]; y += 44;
    }
    // BOTON REINICIAR AJUSTES - NUEVO
    UIButton *bReset = [UIButton buttonWithType:UIButtonTypeSystem];
    bReset.frame = CGRectMake(20, y, w-40, 48);
    [bReset setTitle:@"🔄 Reiniciar ajustes" forState:UIControlStateNormal];
    bReset.backgroundColor = [[UIColor systemOrangeColor] colorWithAlphaComponent:0.15]; bReset.layer.cornerRadius = 12;
    [bReset addTarget:self action:@selector(tapReiniciar) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:bReset]; y += 60;
    scroll.contentSize = CGSizeMake(w, y+40);
}
- (void)cerrar { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)tapAgregar {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Elegir fondo" message:@"JPG, PNG, GIF, HEIC, etc." preferredStyle:UIAlertControllerStyleActionSheet];
    [a addAction:[UIAlertAction actionWithTitle:@"Galería" style:UIAlertActionStyleDefault handler:^(UIAlertAction *_) {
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
    UIAlertController *ok = [UIAlertController alertControllerWithTitle:@"Borrado" message:@"Fondo eliminado" preferredStyle:UIAlertControllerStyleAlert];
    [ok addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:ok animated:YES completion:nil];
}
- (void)tapReiniciar {
    [[FondoManager shared] reiniciarAjustes];
    UIAlertController *ok = [UIAlertController alertControllerWithTitle:@"Reiniciado" message:@"Ajustes vueltos a valores por defecto. Sin negro, translúcido." preferredStyle:UIAlertControllerStyleAlert];
    [ok addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:^(UIAlertAction *_) {
        [self dismissViewControllerAnimated:YES completion:nil];
    }]];
    [self presentViewController:ok animated:YES completion:nil];
}
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary<NSString *,id> *)info {
    NSData *data = nil;
    if (info[UIImagePickerControllerImageURL]) data = [NSData dataWithContentsOfURL:info[UIImagePickerControllerImageURL]];
    if (!data) { UIImage *img = info[UIImagePickerControllerOriginalImage]; if (img) data = UIImageJPEGRepresentation(img, 0.95); }
    [picker dismissViewControllerAnimated:YES completion:^{
        if (data) [[FondoManager shared] guardarData:data];
        UIAlertController *ok = [UIAlertController alertControllerWithTitle:@"Listo" message:@"Fondo aplicado" preferredStyle:UIAlertControllerStyleAlert];
        [ok addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:ok animated:YES completion:nil];
    }];
}
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker { [picker dismissViewControllerAnimated:YES completion:nil]; }
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject; if (!url) return;
    [url startAccessingSecurityScopedResource];
    NSData *d = [NSData dataWithContentsOfURL:url];
    [url stopAccessingSecurityScopedResource];
    [controller dismissViewControllerAnimated:YES completion:^{
        if (d) [[FondoManager shared] guardarData:d];
    }];
}
@end

@implementation FondoManager
+ (instancetype)shared { static FondoManager *s; static dispatch_once_t once; dispatch_once(&once, ^{ s = [FondoManager new]; }); return s; }
- (NSString *)rutaGuardada {
    NSArray *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    return [docs[0] stringByAppendingPathComponent:@"fondo_custom.dat"];
}
- (float)val:(NSString *)k def:(float)d { NSNumber *n = [[NSUserDefaults standardUserDefaults] objectForKey:k]; return n ? n.floatValue : d; }
- (void)setVal:(NSString *)k v:(float)v {
    [[NSUserDefaults standardUserDefaults] setFloat:v forKey:k];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [self aplicarEnTodos];
}
- (void)sliderCambio:(UISlider *)s { NSString *k = objc_getAssociatedObject(s, @"key"); [self setVal:k v:s.value]; }
- (void)modoCambio:(UISegmentedControl *)s { [self setVal:kKeyModo v:(float)s.selectedSegmentIndex]; }
- (void)switchCambio:(UISwitch *)sw { NSString *k = objc_getAssociatedObject(sw, @"key"); [self setVal:k v:sw.on ? 1.0 : 0.0]; }
- (void)reiniciarAjustes {
    // Valores por defecto SIN NEGRO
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
        for (UIViewController *h in ((UITabBarController *)root).viewControllers) [self aplicarFondoEn:h];
    } else {
        [self aplicarFondoEn:root];
        if ([root isKindOfClass:[UINavigationController class]]) {
            for (UIViewController *h in ((UINavigationController *)root).viewControllers) [self aplicarFondoEn:h];
        }
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:@"FondoWA_Cambio" object:nil];
}

// FIX LO NEGRO: limpiar TODAS las vistas, no solo la tabla
- (void)limpiarNegroEnVista:(UIView *)view {
    if (!view) return;
    // No tocar labels, botones, imágenes de perfil, etc.
    if ([view isKindOfClass:[UILabel class]] || [view isKindOfClass:[UIButton class]] || [view isKindOfClass:[UIImageView class]] || [view isKindOfClass:[UITextField class]]) {
        // Solo asegurar que los pills de All/Unread no tengan fondo negro opaco
        if ([view isKindOfClass:[UIButton class]]) {
            // Dejar los botones como están, pero quitar fondo negro sólido si es un contenedor
        }
        return;
    }
    // Todo lo demás: contenedores, barras, stackviews, collection, table, search, etc. -> transparente
    if ([view isKindOfClass:[UITableView class]] || [view isKindOfClass:[UICollectionView class]] || [view isKindOfClass:[UIScrollView class]] || [view isKindOfClass:[UIStackView class]] || [view isKindOfClass:[UIView class]]) {
        view.backgroundColor = [UIColor clearColor];
        if ([view isKindOfClass:[UITableView class]]) {
            ((UITableView *)view).backgroundView = nil;
            ((UITableView *)view).separatorColor = [[UIColor whiteColor] colorWithAlphaComponent:0.12];
        }
        if ([view isKindOfClass:[UICollectionView class]]) {
            ((UICollectionView *)view).backgroundColor = [UIColor clearColor];
        }
    }
    for (UIView *sub in view.subviews) [self limpiarNegroEnVista:sub];
}

- (void)ponerFondoEnVista:(UIView *)view imagen:(UIImage *)img {
    [[view viewWithTag:9999] removeFromSuperview];
    [[view viewWithTag:9998] removeFromSuperview];
    float opacidad = [self val:kKeyOpacidadFondo def:1.0];
    float overlayA = [self val:kKeyOverlay def:0.0];
    float blur = [self val:kKeyBlur def:0.0];
    NSInteger modo = (NSInteger)[self val:kKeyModo def:0];
    float velocidad = [self val:kKeyVelocidad def:1.0];

    // PRIMERO limpiar lo negro
    [self limpiarNegroEnVista:view];

    UIView *container = [[UIView alloc] initWithFrame:view.bounds];
    container.tag = 9999; container.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    container.clipsToBounds = YES;
    [view insertSubview:container atIndex:0];

    UIImageView *iv = [[UIImageView alloc] initWithFrame:container.bounds];
    iv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    iv.clipsToBounds = YES;
    if (modo == 0) iv.contentMode = UIViewContentModeScaleAspectFit;
    else if (modo == 1) iv.contentMode = UIViewContentModeScaleAspectFill;
    else iv.contentMode = UIViewContentModeScaleToFill;
    if (self.gifFrames.count > 1) {
        iv.animationImages = self.gifFrames;
        iv.animationDuration = self.gifDuracion / velocidad;
        iv.animationRepeatCount = 0;
        iv.image = self.gifFrames.firstObject;
        [iv startAnimating];
    } else {
        iv.image = img;
    }
    iv.alpha = opacidad;
    [container addSubview:iv];
    if (modo == 0) {
        UIImageView *back = [[UIImageView alloc] initWithFrame:container.bounds];
        back.image = img; back.contentMode = UIViewContentModeScaleAspectFill; back.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [container insertSubview:back atIndex:0];
        UIVisualEffectView *blurV = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
        blurV.frame = container.bounds; blurV.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        blurV.alpha = 0.9;
        [container insertSubview:blurV atIndex:1];
    }
    if (blur > 0.01) {
        UIVisualEffectView *b = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
        b.frame = container.bounds; b.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight; b.alpha = blur * 0.7;
        [container addSubview:b];
    }
    // Overlay ahora por defecto 0, translúcido
    UIView *overlay = [[UIView alloc] initWithFrame:view.bounds];
    overlay.tag = 9998; overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    overlay.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:overlayA];
    overlay.userInteractionEnabled = NO;
    [view insertSubview:overlay atIndex:1];
    // Volver a limpiar después de poner overlay para que no tape lo negro de nuevo
    // No limpiamos overlay (tag 9998) porque lo acabamos de poner
}

- (void)buscarTablaEn:(UIView *)view fondo:(UIImage *)fondo vc:(UIViewController *)vc {
    for (UIView *sub in view.subviews) {
        if ([sub isKindOfClass:[UITableView class]] || [sub isKindOfClass:[UICollectionView class]]) {
            [self ponerFondoEnVista:vc.view imagen:fondo];
            // También limpiar nav bar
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
- (void)aplicarFondoEn:(UIViewController *)vc {
    if (!vc.view) return;
    NSString *cls = NSStringFromClass([vc class]);
    BOOL esChats = [cls containsString:@"Chat"] || [cls containsString:@"Main"] || [cls containsString:@"List"] || [cls containsString:@"Tab"];
    BOOL esCalls = [cls containsString:@"Call"];
    BOOL esStatus = [cls containsString:@"Status"];
    if (esChats && [self val:kKeyMostrarChats def:1.0] < 0.5) return;
    if (esCalls && [self val:kKeyMostrarCalls def:1.0] < 0.5) return;
    if (esStatus && [self val:kKeyMostrarStatus def:1.0] < 0.5) return;
    UIImage *fondo = [self fondoActual];
    if (!fondo) {
        [[vc.view viewWithTag:9999] removeFromSuperview];
        [[vc.view viewWithTag:9998] removeFromSuperview];
        return;
    }
    UIView *existe = [vc.view viewWithTag:9999];
    if (existe) { [self ponerFondoEnVista:vc.view imagen:fondo]; return; }
    [self buscarTablaEn:vc.view fondo:fondo vc:vc];
    for (UIViewController *child in vc.childViewControllers) [self aplicarFondoEn:child];
}
@end

static void agregarBotonSiEsAjustes(UIViewController *vc) {
    NSString *cls = NSStringFromClass([vc class]);
    BOOL esAjustes = [cls containsString:@"Setting"] || [cls containsString:@"Profile"] || [cls containsString:@"Account"];
    if (!esAjustes) return;
    for (UIBarButtonItem *item in vc.navigationItem.rightBarButtonItems) if (item.tag == 8888) return;
    UIBarButtonItem *btn = [[UIBarButtonItem alloc] initWithTitle:@":c" style:UIBarButtonItemStylePlain target:[FondoManager shared] action:@selector(botonNavPresionado:)];
    btn.tag = 8888; btn.tintColor = [UIColor systemGreenColor];
    objc_setAssociatedObject(btn, @"vc", vc, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSMutableArray *items = [vc.navigationItem.rightBarButtonItems mutableCopy] ?: [NSMutableArray array];
    [items addObject:btn];
    vc.navigationItem.rightBarButtonItems = items;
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
        NSString *cls = NSStringFromClass([vc class]);
        BOOL esLista = [cls containsString:@"Chat"] || [cls containsString:@"Call"] || [cls containsString:@"Status"] || [cls containsString:@"Main"] || [cls containsString:@"Tab"] || [cls containsString:@"List"];
        if (esLista) [[FondoManager shared] aplicarFondoEn:vc];
        if ([vc isKindOfClass:[UITabBarController class]]) {
            for (UIViewController *h in ((UITabBarController *)vc).viewControllers) [[FondoManager shared] aplicarFondoEn:h];
        }
        if ([vc isKindOfClass:[UINavigationController class]]) {
            for (UIViewController *h in ((UINavigationController *)vc).viewControllers) [[FondoManager shared] aplicarFondoEn:h];
        }
    });
}
__attribute__((constructor))
static void init() {
    Method m = class_getInstanceMethod([UIViewController class], @selector(viewDidAppear:));
    orig_viewDidAppear = (void *)method_getImplementation(m);
    method_setImplementation(m, (IMP)new_viewDidAppear);
    [[UITableViewCell appearance] setBackgroundColor:[UIColor clearColor]];
    [[UITableViewCell appearance] setBackgroundView:nil];
}
