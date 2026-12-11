#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <PhotosUI/PhotosUI.h>
#import <UniformTypeIdentifiers/UTCoreTypes.h>

// ---------- SETTINGS ----------
static NSString *kKeyOpacidadFondo = @"FondoWA_opacidadFondo"; // 0-1
static NSString *kKeyOverlay = @"FondoWA_overlay"; // 0-0.8 negro
static NSString *kKeyCellAlpha = @"FondoWA_cellAlpha"; // 0-1 transparencia chats
static NSString *kKeyBlur = @"FondoWA_blur"; // 0-1
static NSString *kKeyBrillo = @"FondoWA_brillo"; // 0.5-1.5
static NSString *kKeyVelocidad = @"FondoWA_velocidad"; // 0.5-2.0
static NSString *kKeyModo = @"FondoWA_modo"; // 0=Completo, 1=Llenar, 2=Estirar
static NSString *kKeyMostrarChats = @"FondoWA_mostrarChats";
static NSString *kKeyMostrarCalls = @"FondoWA_mostrarCalls";
static NSString *kKeyMostrarStatus = @"FondoWA_mostrarStatus";

@interface FondoManager : NSObject <UIImagePickerControllerDelegate, UINavigationControllerDelegate, UIDocumentPickerDelegate>
+ (instancetype)shared;
- (void)mostrarPanelDesde:(UIViewController *)vc;
- (void)aplicarFondoEn:(UIViewController *)vc;
- (UIImage *)fondoActual;
- (NSArray *)framesGIF;
- (NSTimeInterval)duracionGIF;
@property (nonatomic, strong) UIImage *imagenCache;
@property (nonatomic, strong) NSArray *gifFrames;
@property (nonatomic, assign) NSTimeInterval gifDuracion;
@end

@implementation FondoManager
+ (instancetype)shared { static FondoManager *s; static dispatch_once_t once; dispatch_once(&once, ^{ s = [FondoManager new]; }); return s; }
- (NSString *)rutaGuardada {
    NSArray *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    return [docs[0] stringByAppendingPathComponent:@"fondo_custom.dat"];
}
- (float)val:(NSString *)k def:(float)d { NSNumber *n = [[NSUserDefaults standardUserDefaults] objectForKey:k]; return n ? n.floatValue : d; }
- (void)setVal:(NSString *)k v:(float)v { [[NSUserDefaults standardUserDefaults] setFloat:v forKey:k]; [[NSUserDefaults standardUserDefaults] synchronize]; [[NSNotificationCenter defaultCenter] postNotificationName:@"FondoWA_Cambio" object:nil]; }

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
    // Imagen representativa para static
    self.imagenCache = frames.firstObject;
}
- (NSArray *)framesGIF { return self.gifFrames; }
- (NSTimeInterval)duracionGIF { return self.gifDuracion; }

- (void)guardarData:(NSData *)data imagen:(UIImage *)img {
    [data writeToFile:[self rutaGuardada] atomically:YES];
    self.imagenCache = nil; self.gifFrames = nil;
    [self decodificarData:data];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"FondoWA_Cambio" object:nil];
}

// ---------- PANEL DE AJUSTES ----------
- (void)mostrarPanelDesde:(UIViewController *)vc {
    UIViewController *panel = [[UIViewController alloc] init];
    panel.title = @":c  Fondo";
    panel.view.backgroundColor = [UIColor systemBackgroundColor];
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:panel.view.bounds];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [panel.view addSubview:scroll];

    __block CGFloat y = 20;
    void (^addLabel)(NSString *) = ^(NSString *t){
        UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(20, y, scroll.bounds.size.width-40, 22)];
        l.text = t; l.font = [UIFont boldSystemFontOfSize:15]; [scroll addSubview:l]; y += 28;
    };
    void (^addSlider)(NSString *key, float min, float max, float def) = ^(NSString *key, float min, float max, float def){
        UISlider *s = [[UISlider alloc] initWithFrame:CGRectMake(20, y, scroll.bounds.size.width-40, 30)];
        s.minimumValue = min; s.maximumValue = max; s.value = [self val:key def:def];
        s.tag = 1000;
        objc_setAssociatedObject(s, @"key", key, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [s addTarget:self action:@selector(sliderCambio:) forControlEvents:UIControlEventValueChanged];
        [scroll addSubview:s]; y += 44;
    };

    addLabel(@"🖼️ Fondo");
    // Botones galeria / archivos
    UIButton *bGal = [UIButton buttonWithType:UIButtonTypeSystem];
    bGal.frame = CGRectMake(20, y, scroll.bounds.size.width-40, 44);
    [bGal setTitle:@"Elegir de Galería / Archivos (JPG, PNG, GIF, HEIC, WEBP, etc.)" forState:UIControlStateNormal];
    bGal.backgroundColor = [[UIColor systemGreenColor] colorWithAlphaComponent:0.15]; bGal.layer.cornerRadius = 12;
    [bGal addTarget:self action:@selector(elegirFondo:) forControlEvents:UIControlEventTouchUpInside];
    objc_setAssociatedObject(bGal, @"vc", vc, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [scroll addSubview:bGal]; y += 58;

    addLabel(@"Transparencia del fondo");
    addSlider(kKeyOpacidadFondo, 0.2, 1.0, 1.0);
    addLabel(@"Oscurecimiento (lo negro) - bájalo a 0 para translúcido");
    addSlider(kKeyOverlay, 0.0, 0.8, 0.15);
    addLabel(@"Transparencia de los chats / celdas");
    addSlider(kKeyCellAlpha, 0.0, 1.0, 0.35);
    addLabel(@"Desenfoque del fondo (Blur)");
    addSlider(kKeyBlur, 0.0, 1.0, 0.0);
    addLabel(@"Brillo del fondo");
    addSlider(kKeyBrillo, 0.5, 1.5, 1.0);
    addLabel(@"Velocidad del GIF");
    addSlider(kKeyVelocidad, 0.5, 2.0, 1.0);

    addLabel(@"Modo de ajuste (GIF de PC)");
    UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:@[@"Completo (se ve todo)", @"Llenar", @"Estirar"]];
    seg.frame = CGRectMake(20, y, scroll.bounds.size.width-40, 34);
    seg.selectedSegmentIndex = (NSInteger)[self val:kKeyModo def:0];
    [seg addTarget:self action:@selector(modoCambio:) forControlEvents:UIControlEventValueChanged];
    [scroll addSubview:seg]; y += 52;

    addLabel(@"Mostrar en:");
    for (NSArray *t in @[@[@"Chats", kKeyMostrarChats], @[@"Llamadas", kKeyMostrarCalls], @[@"Estados", kKeyMostrarStatus]]) {
        UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(scroll.bounds.size.width-70, y, 50, 30)];
        sw.on = [self val:t[1] def:1.0] > 0.5;
        objc_setAssociatedObject(sw, @"key", t[1], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [sw addTarget:self action:@selector(switchCambio:) forControlEvents:UIControlEventValueChanged];
        [scroll addSubview:sw];
        UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(20, y, 200, 30)]; l.text = t[0]; [scroll addSubview:l]; y += 44;
    }

    UIButton *bQuitar = [UIButton buttonWithType:UIButtonTypeSystem];
    bQuitar.frame = CGRectMake(20, y, scroll.bounds.size.width-40, 44);
    [bQuitar setTitle:@"Quitar fondo" forState:UIControlStateNormal]; bQuitar.tintColor = [UIColor systemRedColor];
    bQuitar.backgroundColor = [[UIColor systemRedColor] colorWithAlphaComponent:0.12]; bQuitar.layer.cornerRadius = 12;
    [bQuitar addTarget:self action:@selector(quitarFondo:) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:bQuitar]; y += 60;

    scroll.contentSize = CGSizeMake(scroll.bounds.size.width, y+20);
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:panel];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [vc presentViewController:nav animated:YES completion:nil];
}
- (void)sliderCambio:(UISlider *)s { NSString *k = objc_getAssociatedObject(s, @"key"); [self setVal:k v:s.value]; }
- (void)modoCambio:(UISegmentedControl *)s { [self setVal:kKeyModo v:(float)s.selectedSegmentIndex]; }
- (void)switchCambio:(UISwitch *)sw { NSString *k = objc_getAssociatedObject(sw, @"key"); [self setVal:k v:sw.on ? 1.0 : 0.0]; }
- (void)quitarFondo:(UIButton *)b { [[NSFileManager defaultManager] removeItemAtPath:[self rutaGuardada] error:nil]; self.imagenCache = nil; self.gifFrames = nil; [[NSNotificationCenter defaultCenter] postNotificationName:@"FondoWA_Cambio" object:nil]; }
- (void)elegirFondo:(UIButton *)b {
    UIViewController *vc = objc_getAssociatedObject(b, @"vc");
    // Selector de archivos - acepta TODO tipo de imagen
    NSArray *types = @[UTTypeImage, UTTypeJPEG, UTTypePNG, UTTypeGIF, UTTypeHEIC, UTTypeWebP, UTTypeBMP, UTTypeTIFF];
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:types];
    picker.delegate = self; picker.allowsMultipleSelection = NO;
    objc_setAssociatedObject(picker, @"vc", vc, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // También ofrecer galería
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Elegir fondo" message:@"Puedes subir cualquier imagen o GIF" preferredStyle:UIAlertControllerStyleActionSheet];
    [a addAction:[UIAlertAction actionWithTitle:@"Archivos (todo tipo)" style:UIAlertActionStyleDefault handler:^(UIAlertAction *_) { [vc presentViewController:picker animated:YES completion:nil]; }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Galería" style:UIAlertActionStyleDefault handler:^(UIAlertAction *_) {
        UIImagePickerController *p = [UIImagePickerController new]; p.delegate = self; p.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
        [vc presentViewController:p animated:YES completion:nil];
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [vc presentViewController:a animated:YES completion:nil];
}
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject; if (!url) return;
    [url startAccessingSecurityScopedResource];
    NSData *d = [NSData dataWithContentsOfURL:url];
    [url stopAccessingSecurityScopedResource];
    if (d) [self guardarData:d imagen:nil];
    [controller dismissViewControllerAnimated:YES completion:nil];
}
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary<NSString *,id> *)info {
    NSData *data = nil;
    if (info[UIImagePickerControllerImageURL]) data = [NSData dataWithContentsOfURL:info[UIImagePickerControllerImageURL]];
    if (!data) { UIImage *img = info[UIImagePickerControllerOriginalImage]; if (img) data = UIImageJPEGRepresentation(img, 0.95); }
    if (data) [self guardarData:data imagen:nil];
    [picker dismissViewControllerAnimated:YES completion:nil];
}
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker { [picker dismissViewControllerAnimated:YES completion:nil]; }

// ---------- APLICAR FONDO ----------
- (void)ponerFondoEnVista:(UIView *)view imagen:(UIImage *)img {
    // Limpiar viejo
    [[view viewWithTag:9999] removeFromSuperview];
    [[view viewWithTag:9998] removeFromSuperview];
    [[view viewWithTag:9997] removeFromSuperview];

    float opacidad = [self val:kKeyOpacidadFondo def:1.0];
    float overlayA = [self val:kKeyOverlay def:0.15];
    float brillo = [self val:kKeyBrillo def:1.0];
    float blur = [self val:kKeyBlur def:0.0];
    NSInteger modo = (NSInteger)[self val:kKeyModo def:0];
    float velocidad = [self val:kKeyVelocidad def:1.0];

    // Contenedor con blur si hay
    UIView *container = [[UIView alloc] initWithFrame:view.bounds];
    container.tag = 9999; container.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    container.clipsToBounds = YES;
    [view insertSubview:container atIndex:0];

    // Fondo principal
    UIImageView *iv = [[UIImageView alloc] initWithFrame:container.bounds];
    iv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    iv.clipsToBounds = YES;
    // MODO: 0=Completo (se ve todo como PC), 1=Llenar, 2=Estirar
    if (modo == 0) iv.contentMode = UIViewContentModeScaleAspectFit;
    else if (modo == 1) iv.contentMode = UIViewContentModeScaleAspectFill;
    else iv.contentMode = UIViewContentModeScaleToFill;

    // FIX GIF: usar animationImages para que sí se mueva
    if (self.gifFrames.count > 1) {
        iv.animationImages = self.gifFrames;
        iv.animationDuration = self.gifDuracion / velocidad;
        iv.animationRepeatCount = 0;
        iv.image = self.gifFrames.firstObject;
        [iv startAnimating];
    } else {
        iv.image = img;
    }
    // Brillo y opacidad
    iv.alpha = opacidad;
    // Filtro de brillo simple con overlay blanco/negro
    [container addSubview:iv];

    // Si modo Completo, fondo borroso detrás para que no se vea negro y se vea profesional
    if (modo == 0) {
        UIImageView *back = [[UIImageView alloc] initWithFrame:container.bounds];
        back.image = img; back.contentMode = UIViewContentModeScaleAspectFill; back.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [container insertSubview:back atIndex:0];
        UIVisualEffectView *blurV = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
        blurV.frame = container.bounds; blurV.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        blurV.alpha = 0.9;
        [container insertSubview:blurV atIndex:1];
        // iv queda encima
    }

    // Blur general
    if (blur > 0.01) {
        UIVisualEffectView *b = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
        b.frame = container.bounds; b.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight; b.alpha = blur * 0.7;
        [container addSubview:b];
    }

    // Overlay translúcido - ya NO negro sólido, ajustable
    UIView *overlay = [[UIView alloc] initWithFrame:view.bounds];
    overlay.tag = 9998; overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    overlay.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:overlayA];
    overlay.userInteractionEnabled = NO;
    [view insertSubview:overlay atIndex:1];

    // Celdas translúcidas
    float cellA = [self val:kKeyCellAlpha def:0.35];
    UIView *glass = [[UIView alloc] initWithFrame:view.bounds];
    glass.tag = 9997; glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    glass.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:cellA * 0.0]; // no tapa, solo marca
    glass.userInteractionEnabled = NO;
    // Guardar alpha para celdas en defaults, se usa en appearance
    [[NSUserDefaults standardUserDefaults] setFloat:cellA forKey:@"FondoWA_cellAlphaActual"];
}

- (void)buscarTablaEn:(UIView *)view fondo:(UIImage *)fondo vc:(UIViewController *)vc {
    for (UIView *sub in view.subviews) {
        if ([sub isKindOfClass:[UITableView class]]) {
            UITableView *t = (UITableView *)sub;
            t.backgroundView = nil; t.backgroundColor = [UIColor clearColor];
            t.separatorColor = [[UIColor whiteColor] colorWithAlphaComponent:0.15];
            [self ponerFondoEnVista:vc.view imagen:fondo];
            return;
        }
        if ([sub isKindOfClass:[UICollectionView class]]) {
            ((UICollectionView *)sub).backgroundColor = [UIColor clearColor];
            [self ponerFondoEnVista:vc.view imagen:fondo];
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
    // Respetar toggles
    if (esChats && [self val:kKeyMostrarChats def:1.0] < 0.5) return;
    if (esCalls && [self val:kKeyMostrarCalls def:1.0] < 0.5) return;
    if (esStatus && [self val:kKeyMostrarStatus def:1.0] < 0.5) return;

    UIImage *fondo = [self fondoActual];
    if (!fondo) {
        [[vc.view viewWithTag:9999] removeFromSuperview];
        [[vc.view viewWithTag:9998] removeFromSuperview];
        return;
    }
    // Si ya existe, actualizar animación y opacidad sin duplicar
    UIView *existe = [vc.view viewWithTag:9999];
    if (existe) {
        // Reaplicar para actualizar sliders
        [self ponerFondoEnVista:vc.view imagen:fondo];
        return;
    }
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
    [[NSNotificationCenter defaultCenter] addObserverForName:@"FondoWA_Cambio" object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *n) {
        UIWindow *win = nil;
        for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
            if ([s isKindOfClass:[UIWindowScene class]]) { win = ((UIWindowScene *)s).windows.firstObject; break; }
        }
        UIViewController *vc = win.rootViewController;
        while (vc.presentedViewController) vc = vc.presentedViewController;
        if ([vc isKindOfClass:[UITabBarController class]]) {
            for (UIViewController *h in ((UITabBarController *)vc).viewControllers) [[FondoManager shared] aplicarFondoEn:h];
        } else [[FondoManager shared] aplicarFondoEn:vc];
    }];
}
