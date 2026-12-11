#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <PhotosUI/PhotosUI.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <ImageIO/ImageIO.h>
#import <CoreImage/CoreImage.h>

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
static NSString *kKeyMostrarAjustes = @"FondoWA_mostrarAjustes";
static NSString *kKeyMostrarChatFondo = @"FondoWA_mostrarChatFondo";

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
- (UIImage *)fondoChatActual;
- (void)reiniciarAjustes;
@property (nonatomic, strong) UIImage *imagenCache;
@property (nonatomic, strong) NSArray *gifFrames;
@property (nonatomic, assign) NSTimeInterval gifDuracion;
@property (nonatomic, strong) UIImage *chatImagenCache;
@property (nonatomic, strong) NSArray *chatGifFrames;
@property (nonatomic, assign) NSTimeInterval chatGifDuracion;
- (float)val:(NSString *)k def:(float)d;
- (void)setVal:(NSString *)k v:(float)v;
- (void)guardarData:(NSData *)data;
- (void)guardarDataChat:(NSData *)data;
- (NSString *)rutaGuardada;
- (NSString *)rutaChatGuardada;
- (void)actualizarEnTiempoReal;
- (void)limpiarNegroEnVista:(UIView *)view;
- (void)quitarFondoDe:(UIViewController *)vc;
@end

@interface FondoSettingsVC : UIViewController <UIImagePickerControllerDelegate, UINavigationControllerDelegate, UIDocumentPickerDelegate>
@property (nonatomic, assign) BOOL modoChat;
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
        [s addTarget:m action:@selector(sliderCambioFinal:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside];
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

    label(@"GIF dentro de los chats");
    UIView *chatCard = GlassCard(CGRectMake(pad, y, cw, 126));
    [scroll addSubview:chatCard];
    UILabel *ct = [[UILabel alloc] initWithFrame:CGRectMake(14, 12, cw-28, 22)];
    ct.text = @"Fondo animado en conversaciones"; ct.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold]; ct.textColor = [UIColor whiteColor]; [chatCard addSubview:ct];
    UILabel *cs = [[UILabel alloc] initWithFrame:CGRectMake(14, 36, cw-28, 18)];
    cs.text = @"Se pone detras de los mensajes, no tapa nada."; cs.font = [UIFont systemFontOfSize:12]; cs.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.7]; [chatCard addSubview:cs];
    UIButton *bChat = GlassButton(CGRectMake(14, 68, cw-28, 44), @"Seleccionar GIF para chats", [UIColor systemGreenColor]);
    [bChat addTarget:self action:@selector(tapAgregarChat) forControlEvents:UIControlEventTouchUpInside];
    [chatCard addSubview:bChat]; y += 140;

    UIView *chatToggleCard = GlassCard(CGRectMake(pad, y, cw, 52));
    [scroll addSubview:chatToggleCard];
    UILabel *cl = [[UILabel alloc] initWithFrame:CGRectMake(14, 15, 200, 22)]; cl.text = @"Activar GIF en chats"; cl.textColor = [UIColor whiteColor]; cl.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium]; [chatToggleCard addSubview:cl];
    UISwitch *swChat = [[UISwitch alloc] initWithFrame:CGRectMake(cw-66, 10, 50, 30)];
    swChat.on = [m val:kKeyMostrarChatFondo def:0.0] > 0.5;
    swChat.onTintColor = [UIColor systemGreenColor];
    objc_setAssociatedObject(swChat, @"key", kKeyMostrarChatFondo, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [swChat addTarget:m action:@selector(switchCambio:) forControlEvents:UIControlEventValueChanged];
    [chatToggleCard addSubview:swChat]; y += 62;

    UIButton *bDelChat = GlassButton(CGRectMake(pad, y, cw, 48), @"Quitar GIF de chats", [UIColor systemRedColor]);
    [bDelChat addTarget:self action:@selector(tapBorrarChat) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:bDelChat]; y += 60;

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
    NSArray *toggles = @[@[@"Lista de chats", kKeyMostrarChats], @[@"Lista de llamadas", kKeyMostrarCalls], @[@"Estados", kKeyMostrarStatus], @[@"Archivados", kKeyMostrarArchivados], @[@"Ajustes", kKeyMostrarAjustes]];
    for (NSArray *t in toggles) {
        UIView *card = GlassCard(CGRectMake(pad, y, cw, 52));
        [scroll addSubview:card];
        UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(14, 15, 200, 22)]; l.text = t[0]; l.textColor = [UIColor whiteColor]; l.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium]; [card addSubview:l];
        UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(cw-66, 10, 50, 30)];
        float def = [t[1] isEqualToString:kKeyMostrarAjustes] ? 0.0 : 1.0;
        if ([t[1] isEqualToString:kKeyMostrarArchivados]) def = 1.0;
        sw.on = [m val:t[1] def:def] > 0.5;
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
- (void)mostrarPickerChat {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"GIF para chats" message:@"Elige un GIF. Se pondra detras de los mensajes." preferredStyle:UIAlertControllerStyleActionSheet];
    [a addAction:[UIAlertAction actionWithTitle:@"Galeria" style:UIAlertActionStyleDefault handler:^(UIAlertAction *_) {
        UIImagePickerController *p = [UIImagePickerController new]; p.delegate = self; p.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
        self.modoChat = YES;
        [self presentViewController:p animated:YES completion:nil];
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Archivos" style:UIAlertActionStyleDefault handler:^(UIAlertAction *_) {
        NSArray *types = @[UTTypeImage, UTTypeJPEG, UTTypePNG, UTTypeGIF, UTTypeHEIC];
        UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:types];
        picker.delegate = self; picker.allowsMultipleSelection = NO;
        self.modoChat = YES;
        [self presentViewController:picker animated:YES completion:nil];
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    if (a.popoverPresentationController) { a.popoverPresentationController.sourceView = self.view; a.popoverPresentationController.sourceRect = CGRectMake(self.view.bounds.size.width/2, 100, 1, 1); }
    [self presentViewController:a animated:YES completion:nil];
}
- (void)tapAgregarChat { self.modoChat = YES; [self mostrarPickerChat]; }
- (void)tapBorrarChat {
    FondoManager *m = [FondoManager shared];
    [[NSFileManager defaultManager] removeItemAtPath:[m rutaChatGuardada] error:nil];
    m.chatImagenCache = nil; m.chatGifFrames = nil;
    [[NSUserDefaults standardUserDefaults] setFloat:0.0 forKey:kKeyMostrarChatFondo];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [m aplicarEnTodos];
    UIAlertController *ok = [UIAlertController alertControllerWithTitle:@"GIF quitado" message:@"Se quito el GIF de los chats." preferredStyle:UIAlertControllerStyleAlert];
    [ok addAction:[UIAlertAction actionWithTitle:@"Aceptar" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:ok animated:YES completion:nil];
}
- (void)tapAgregar {
    self.modoChat = NO;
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
    BOOL esChat = self.modoChat;
    [picker dismissViewControllerAnimated:YES completion:^{
        if (data) {
            if (esChat) {
                [[FondoManager shared] guardarDataChat:data];
                [[NSUserDefaults standardUserDefaults] setFloat:1.0 forKey:kKeyMostrarChatFondo];
                [[NSUserDefaults standardUserDefaults] synchronize];
                [[FondoManager shared] aplicarEnTodos];
            } else [[FondoManager shared] guardarData:data];
        }
        UIAlertController *ok = [UIAlertController alertControllerWithTitle:@"Fondo aplicado" message:esChat ? @"GIF aplicado en los chats." : @"El fondo se aplico en las listas." preferredStyle:UIAlertControllerStyleAlert];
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
    BOOL esChat = self.modoChat;
    [controller dismissViewControllerAnimated:YES completion:^{
        if (d) {
            if (esChat) {
                [[FondoManager shared] guardarDataChat:d];
                [[NSUserDefaults standardUserDefaults] setFloat:1.0 forKey:kKeyMostrarChatFondo];
                [[NSUserDefaults standardUserDefaults] synchronize];
                [[FondoManager shared] aplicarEnTodos];
            } else [[FondoManager shared] guardarData:d];
        }
    }];
}
@end

@implementation FondoManager
+ (instancetype)shared { static FondoManager *s; static dispatch_once_t once; dispatch_once(&once, ^{ s = [FondoManager new]; }); return s; }
- (NSString *)rutaGuardada {
    NSArray *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    return [docs[0] stringByAppendingPathComponent:@"fondo_custom.dat"];
}
- (NSString *)rutaChatGuardada {
    NSArray *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    return [docs[0] stringByAppendingPathComponent:@"fondo_chat.dat"];
}
- (float)val:(NSString *)k def:(float)d { NSNumber *n = [[NSUserDefaults standardUserDefaults] objectForKey:k]; return n ? n.floatValue : d; }
- (void)setVal:(NSString *)k v:(float)v { [[NSUserDefaults standardUserDefaults] setFloat:v forKey:k]; [[NSUserDefaults standardUserDefaults] synchronize]; }
- (UIWindow *)ventanaActiva {
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]] && s.activationState == UISceneActivationStateForegroundActive) {
            UIWindowScene *ws = (UIWindowScene *)s;
            for (UIWindow *w in ws.windows) if (w.isKeyWindow) return w;
            if (ws.windows.firstObject) return ws.windows.firstObject;
        }
    }
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]]) {
            UIWindow *w = ((UIWindowScene *)s).windows.firstObject;
            if (w) return w;
        }
    }
    return nil;
}
- (void)actualizarEnTiempoReal {
    float op = [self val:kKeyOpacidadFondo def:1.0];
    float ov = [self val:kKeyOverlay def:0.0];
    float cellA = [self val:kKeyCellAlpha def:0.0];
    float brillo = [self val:kKeyBrillo def:1.0];
    float velocidad = [self val:kKeyVelocidad def:1.0];
    UIWindow *win = [self ventanaActiva];
    if (!win) return;
    NSMutableArray *cola = [NSMutableArray arrayWithObject:win];
    while (cola.count) {
        UIView *v = cola.firstObject; [cola removeObjectAtIndex:0];
        if (!v.window && v != win) continue;
        UIView *cont = [v viewWithTag:9999];
        if (cont) {
            for (UIView *sub in cont.subviews) {
                if ([sub isKindOfClass:[UIImageView class]]) {
                    UIImageView *iv = (UIImageView *)sub;
                    iv.alpha = op;
                    if (iv.animationImages.count > 1) {
                        NSTimeInterval base = (self.gifFrames == iv.animationImages) ? self.gifDuracion : self.chatGifDuracion;
                        iv.animationDuration = base / velocidad;
                        if (!iv.isAnimating) [iv startAnimating];
                    }
                }
            }
            UIView *brilloV = [cont viewWithTag:9997];
            if (brilloV) {
                if (brillo > 1.0) {
                    brilloV.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:(brillo - 1.0) * 0.6];
                } else {
                    brilloV.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:(1.0 - brillo) * 0.8];
                }
            }
        }
        UIView *overlay = [v viewWithTag:9998];
        if (overlay) overlay.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:ov];
        if ([v isKindOfClass:[UITableView class]]) {
            for (UITableViewCell *c in ((UITableView *)v).visibleCells) {
                c.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:cellA];
                c.contentView.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:cellA];
            }
        }
        [cola addObjectsFromArray:v.subviews];
    }
}
- (void)sliderCambio:(UISlider *)s {
    NSString *k = objc_getAssociatedObject(s, @"key");
    [self setVal:k v:s.value];
    [self actualizarEnTiempoReal];
}
- (void)sliderCambioFinal:(UISlider *)s {
    NSString *k = objc_getAssociatedObject(s, @"key");
    [self setVal:k v:s.value];
    [self actualizarEnTiempoReal];
    [self aplicarEnTodos];
}
- (void)modoCambio:(UISegmentedControl *)s {
    [self setVal:kKeyModo v:(float)s.selectedSegmentIndex];
    [self aplicarEnTodos];
}
- (void)switchCambio:(UISwitch *)sw {
    NSString *k = objc_getAssociatedObject(sw, @"key");
    [self setVal:k v:sw.on ? 1.0 : 0.0];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [self aplicarEnTodos]; });
}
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
    [[NSUserDefaults standardUserDefaults] setFloat:0.0 forKey:kKeyMostrarAjustes];
    [[NSUserDefaults standardUserDefaults] setFloat:0.0 forKey:kKeyMostrarChatFondo];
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
- (UIImage *)fondoChatActual {
    if (self.chatImagenCache) return self.chatImagenCache;
    NSData *data = [NSData dataWithContentsOfFile:[self rutaChatGuardada]];
    if (!data) return nil;
    [self decodificarDataChat:data];
    return self.chatImagenCache;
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
                total += (delay && delay.doubleValue > 0.01) ? delay.doubleValue : 0.1;
                CFRelease(props);
            } else total += 0.1;
        }
    }
    CFRelease(src);
    self.gifFrames = frames;
    self.gifDuracion = total > 0 ? total : 1.0;
    self.imagenCache = frames.firstObject;
}
- (void)decodificarDataChat:(NSData *)data {
    self.chatGifFrames = nil;
    CGImageSourceRef src = CGImageSourceCreateWithData((__bridge CFDataRef)data, NULL);
    if (!src) { self.chatImagenCache = [UIImage imageWithData:data]; return; }
    size_t count = CGImageSourceGetCount(src);
    if (count <= 1) { CFRelease(src); self.chatImagenCache = [UIImage imageWithData:data]; return; }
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
                total += (delay && delay.doubleValue > 0.01) ? delay.doubleValue : 0.1;
                CFRelease(props);
            } else total += 0.1;
        }
    }
    CFRelease(src);
    self.chatGifFrames = frames;
    self.chatGifDuracion = total > 0 ? total : 1.0;
    self.chatImagenCache = frames.firstObject;
}
- (void)guardarData:(NSData *)data {
    [data writeToFile:[self rutaGuardada] atomically:YES];
    self.imagenCache = nil; self.gifFrames = nil;
    [self decodificarData:data];
    [self aplicarEnTodos];
}
- (void)guardarDataChat:(NSData *)data {
    [data writeToFile:[self rutaChatGuardada] atomically:YES];
    self.chatImagenCache = nil; self.chatGifFrames = nil;
    [self decodificarDataChat:data];
    [self aplicarEnTodos];
}
- (void)mostrarPanelDesde:(UIViewController *)vc {
    FondoSettingsVC *panel = [FondoSettingsVC new];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:panel];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [vc presentViewController:nav animated:YES completion:nil];
}
- (void)quitarFondoDe:(UIViewController *)vc {
    if (!vc.view) return;
    if (vc.isBeingDismissed || vc.isMovingFromParentViewController) return;
    for (UIView *sub in [vc.view.subviews copy]) {
        if (sub.tag == 9999 || sub.tag == 9998) [sub removeFromSuperview];
    }
    if (vc.view.window) vc.view.backgroundColor = [UIColor systemBackgroundColor];
}
- (void)aplicarEnTodos {
    UIWindow *win = [self ventanaActiva];
    if (!win) return;
    NSMutableArray *cola = [NSMutableArray array];
    NSMutableArray *vistos = [NSMutableArray array];
    if (win.rootViewController) [cola addObject:win.rootViewController];
    while (cola.count) {
        UIViewController *vc = cola.firstObject; [cola removeObjectAtIndex:0];
        if (!vc || [vistos containsObject:vc]) continue;
        if (vc.isBeingDismissed || vc.isMovingFromParentViewController) continue;
        [vistos addObject:vc];
        [self aplicarFondoEn:vc];
        if ([vc isKindOfClass:[UITabBarController class]]) [cola addObjectsFromArray:((UITabBarController *)vc).viewControllers];
        if ([vc isKindOfClass:[UINavigationController class]]) [cola addObjectsFromArray:((UINavigationController *)vc).viewControllers];
        if (vc.presentedViewController) [cola addObject:vc.presentedViewController];
        [cola addObjectsFromArray:vc.childViewControllers];
    }
}
- (BOOL)esBarraEscribir:(UIView *)view {
    NSString *cls = NSStringFromClass([view class]);
    if ([cls containsString:@"Input"] || [cls containsString:@"Composer"] || [cls containsString:@"Keyboard"] || [cls containsString:@"MessageInput"] || [cls containsString:@"ChatInput"] || [cls containsString:@"TextInput"] || [cls containsString:@"InputAccessory"] || [cls containsString:@"ConversationInput"] || [cls containsString:@"WAMessageInput"] || [cls containsString:@"InputBar"]) return YES;
    if ([view isKindOfClass:[UITextView class]]) return YES;
    if ([view isKindOfClass:[UITextField class]]) return YES;
    if (view.frame.origin.y > 600) {
        for (UIView *sub in view.subviews) if ([sub isKindOfClass:[UITextView class]] || [sub isKindOfClass:[UITextField class]]) return YES;
    }
    return NO;
}
- (BOOL)esExcluido:(UIViewController *)vc {
    NSString *cls = NSStringFromClass([vc class]);
    if ([cls containsString:@"Contact"]) return YES;
    if ([cls containsString:@"Person"]) return YES;
    if ([cls containsString:@"Profile"] && ![cls containsString:@"ProfileEdit"]) return YES;
    if ([cls containsString:@"Info"] && ![cls containsString:@"AccountInfo"]) return YES;
    if ([cls containsString:@"Business"]) return YES;
    if ([cls containsString:@"GroupInfo"]) return YES;
    if ([cls containsString:@"ChatInfo"]) return YES;
    if ([cls containsString:@"StatusViewer"]) return YES;
    if ([cls containsString:@"StoryViewer"]) return YES;
    if ([cls containsString:@"StatusDetail"]) return YES;
    if ([cls containsString:@"MediaViewer"]) return YES;
    if ([cls containsString:@"Player"]) return YES;
    if ([cls containsString:@"Camera"]) return YES;
    if ([cls containsString:@"ImagePreview"]) return YES;
    if ([cls containsString:@"Video"]) return YES;
    if ([cls containsString:@"Viewer"]) return YES;
    if ([cls containsString:@"Detail"] && ![cls containsString:@"ChatDetail"]) return YES;
    return NO;
}
- (void)hacerBlurTransparenteEnChat:(UIViewController *)vc {
    if (!vc.view) return;
    if (!vc.view.window) return;
    if (vc.navigationController) {
        UINavigationBar *navBar = vc.navigationController.navigationBar;
        navBar.backgroundColor = [UIColor clearColor];
        navBar.barTintColor = [UIColor clearColor];
        [navBar setBackgroundImage:[UIImage new] forBarMetrics:UIBarMetricsDefault];
        navBar.shadowImage = [UIImage new];
        navBar.translucent = YES;
        navBar.opaque = NO;
        for (UIView *sub in navBar.subviews) {
            if ([sub isKindOfClass:[UIVisualEffectView class]]) {
                ((UIVisualEffectView *)sub).effect = nil;
                sub.alpha = 1;
                sub.hidden = NO;
                sub.backgroundColor = [UIColor clearColor];
            }
            if ([sub isKindOfClass:[UIImageView class]]) sub.alpha = 0;
        }
    }
    CGFloat h = vc.view.bounds.size.height;
    NSMutableArray *cola = [NSMutableArray arrayWithObject:vc.view];
    while (cola.count) {
        UIView *v = cola.firstObject; [cola removeObjectAtIndex:0];
        if (!v.window) continue;
        CGRect r = [v convertRect:v.bounds toView:nil];
        BOOL esHeader = r.origin.y < 120;
        BOOL esInput = r.origin.y > h - 140;
        if ([v isKindOfClass:[UIVisualEffectView class]] && (esHeader || esInput)) {
            ((UIVisualEffectView *)v).effect = nil;
            v.alpha = 1;
            v.hidden = NO;
            v.backgroundColor = [UIColor clearColor];
            if (v.superview) v.superview.backgroundColor = [UIColor clearColor];
        }
        if (esInput) {
            NSString *cn = NSStringFromClass([v class]);
            if ([cn containsString:@"Bar"] || [cn containsString:@"Input"] || [cn containsString:@"Toolbar"]) {
                if (![v isKindOfClass:[UIButton class]] && ![v isKindOfClass:[UITextView class]] && ![v isKindOfClass:[UITextField class]] && ![v isKindOfClass:[UILabel class]] && ![v isKindOfClass:[UIVisualEffectView class]]) {
                    v.backgroundColor = [UIColor clearColor];
                }
            }
        }
        [cola addObjectsFromArray:v.subviews];
    }
    NSMutableArray *cola2 = [NSMutableArray arrayWithObject:vc.view];
    while (cola2.count) {
        UIView *v = cola2.firstObject; [cola2 removeObjectAtIndex:0];
        if ([v isKindOfClass:[UITextView class]] || [v isKindOfClass:[UITextField class]]) {
            v.alpha = 1;
            v.hidden = NO;
            v.backgroundColor = [UIColor clearColor];
            if (v.superview) {
                v.superview.alpha = 1;
                v.superview.hidden = NO;
                v.superview.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.35];
                v.superview.layer.cornerRadius = 18;
                v.superview.clipsToBounds = YES;
                if (v.superview.superview) {
                    v.superview.superview.alpha = 1;
                    v.superview.superview.hidden = NO;
                    v.superview.superview.backgroundColor = [UIColor clearColor];
                }
            }
        }
        [cola2 addObjectsFromArray:v.subviews];
    }
    if (vc.view.inputAccessoryView) {
        vc.view.inputAccessoryView.backgroundColor = [UIColor clearColor];
        vc.view.inputAccessoryView.alpha = 1;
        vc.view.inputAccessoryView.hidden = NO;
        for (UIView *sub in vc.view.inputAccessoryView.subviews) {
            if ([sub isKindOfClass:[UIVisualEffectView class]]) {
                ((UIVisualEffectView *)sub).effect = nil;
                sub.hidden = NO;
                sub.alpha = 1;
            }
        }
    }
}
- (void)ponerGifEnChat:(UIViewController *)vc {
    if (!vc.view.window) return;
    UIImage *gif = [self fondoChatActual];
    if (!gif) return;
    for (UIView *sub in vc.view.subviews) {
        if (sub.tag == 9999) return;
    }
    float velocidad = [self val:kKeyVelocidad def:1.0];
    float opacidad = [self val:kKeyOpacidadFondo def:0.9];
    float brillo = [self val:kKeyBrillo def:1.0];
    UIView *container = [[UIView alloc] initWithFrame:vc.view.bounds];
    container.tag = 9999; container.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    container.clipsToBounds = YES;
    container.userInteractionEnabled = NO;
    [vc.view insertSubview:container atIndex:0];
    [vc.view sendSubviewToBack:container];
    UIImageView *iv = [[UIImageView alloc] initWithFrame:container.bounds];
    iv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    iv.clipsToBounds = YES;
    iv.userInteractionEnabled = NO;
    iv.contentMode = UIViewContentModeScaleAspectFill;
    if (self.chatGifFrames.count > 1) {
        iv.animationImages = self.chatGifFrames;
        iv.animationDuration = self.chatGifDuracion / velocidad;
        iv.animationRepeatCount = 0;
        iv.image = self.chatGifFrames.firstObject;
        [iv startAnimating];
    } else { iv.image = gif; }
    iv.alpha = opacidad;
    [container addSubview:iv];

    UIView *brilloV = [[UIView alloc] initWithFrame:container.bounds];
    brilloV.tag = 9997;
    brilloV.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    brilloV.userInteractionEnabled = NO;
    if (brillo > 1.0) brilloV.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:(brillo - 1.0) * 0.6];
    else brilloV.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:(1.0 - brillo) * 0.8];
    [container addSubview:brilloV];

    UIView *osc = [[UIView alloc] initWithFrame:container.bounds];
    osc.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    osc.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.25];
    osc.userInteractionEnabled = NO;
    osc.tag = 9998;
    [vc.view insertSubview:osc atIndex:1];
    [vc.view sendSubviewToBack:osc];
    [vc.view sendSubviewToBack:container];
    for (UIView *sub in vc.view.subviews) {
        if ([sub isKindOfClass:[UITableView class]] || [sub isKindOfClass:[UICollectionView class]]) {
            sub.backgroundColor = [UIColor clearColor];
            if ([sub isKindOfClass:[UITableView class]]) ((UITableView *)sub).backgroundView = nil;
        }
    }
}
- (void)limpiarNegroEnVista:(UIView *)view {
    if (!view) return;
    if (!view.window) return;
    if ([view isKindOfClass:[UITabBar class]]) return;
    if ([self esBarraEscribir:view]) return;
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
        for (UIView *sub in view.subviews) [self limpiarNegroEnVista:sub];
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
        for (UIView *sub in cell.contentView.subviews) {
            if ([sub isKindOfClass:[UILabel class]]) continue;
            if ([sub isKindOfClass:[UIImageView class]]) continue;
            NSString *texto = @"";
            for (UIView *h in cell.contentView.subviews) if ([h isKindOfClass:[UILabel class]]) texto = ((UILabel *)h).text ?: @"";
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
        for (UIView *sub in cell.contentView.subviews) {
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
            return;
        }
        return;
    }
    if ([view isKindOfClass:[UIImageView class]]) return;
    if ([view isKindOfClass:[UITextField class]]) return;
    if ([view isKindOfClass:[UITextView class]]) return;
    if ([view isKindOfClass:[UIVisualEffectView class]]) {
        if (view.tag == 9999 || view.tag == 9998) return;
        ((UIVisualEffectView *)view).effect = nil;
        view.backgroundColor = [UIColor clearColor];
        view.alpha = 1;
        return;
    }
    if ([view isKindOfClass:[UIView class]]) {
        UIColor *bg = view.backgroundColor;
        if (bg) {
            CGFloat r,g,b,a;
            if ([bg getRed:&r green:&g blue:&b alpha:&a]) {
                BOOL esGris = fabs(r-g) < 0.05 && fabs(g-b) < 0.05 && r > 0.05 && r < 0.95;
                BOOL esNegro = r < 0.15 && g < 0.15 && b < 0.15 && a > 0.8;
                if (esNegro || (esGris && a > 0.8)) view.backgroundColor = [UIColor clearColor];
            }
        } else {
            view.backgroundColor = [UIColor clearColor];
        }
        if ([view isKindOfClass:[UITableView class]]) {
            ((UITableView *)view).backgroundView = nil;
            ((UITableView *)view).backgroundColor = [UIColor clearColor];
            ((UITableView *)view).separatorColor = [[UIColor whiteColor] colorWithAlphaComponent:0.10];
            ((UITableView *)view).tableFooterView.backgroundColor = [UIColor clearColor];
            ((UITableView *)view).tableHeaderView.backgroundColor = [UIColor clearColor];
        }
        if ([view isKindOfClass:[UICollectionView class]]) {
            ((UICollectionView *)view).backgroundColor = [UIColor clearColor];
            ((UICollectionView *)view).backgroundView = nil;
        }
    }
    for (UIView *sub in [view.subviews copy]) {
        if ([sub isKindOfClass:[UITabBar class]]) continue;
        if ([self esBarraEscribir:sub]) continue;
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
        for (UIView *sub in tabBar.superview.subviews) {
            if (sub == tabBar) continue;
            if (sub.tag == 9999 || sub.tag == 9998) continue;
            UIColor *bg = sub.backgroundColor;
            if (bg) {
                CGFloat r,g,b,a;
                if ([bg getRed:&r green:&g blue:&b alpha:&a]) {
                    BOOL esGris = fabs(r-g) < 0.08 && fabs(g-b) < 0.08 && r > 0.05 && r < 0.95;
                    if (esGris) sub.backgroundColor = [UIColor clearColor];
                }
            }
            if ([sub isKindOfClass:[UIVisualEffectView class]]) {
                ((UIVisualEffectView *)sub).effect = nil;
                sub.backgroundColor = [UIColor clearColor];
            }
        }
    }
    tabBar.backgroundImage = [UIImage new];
    tabBar.shadowImage = [UIImage new];
    tabBar.backgroundColor = [UIColor clearColor];
    tabBar.barTintColor = [UIColor clearColor];
    tabBar.translucent = YES;
    for (UIView *sub in tabBar.subviews) {
        if ([sub isKindOfClass:[UIImageView class]]) sub.alpha = 0;
    }
}
- (void)ponerFondoEnVista:(UIView *)view imagen:(UIImage *)img {
    if (!view.window) return;
    for (UIView *sub in [view.subviews copy]) {
        if (sub.tag == 9999 || sub.tag == 9998) [sub removeFromSuperview];
    }
    float opacidad = [self val:kKeyOpacidadFondo def:1.0];
    float overlayA = [self val:kKeyOverlay def:0.0];
    float blur = [self val:kKeyBlur def:0.0];
    float brillo = [self val:kKeyBrillo def:1.0];
    NSInteger modo = (NSInteger)[self val:kKeyModo def:0];
    float velocidad = [self val:kKeyVelocidad def:1.0];
    [self limpiarNegroEnVista:view];
    __weak UIView *weakView = view;
    __weak typeof(self) weakSelf = self;
    for (int i = 1; i <= 3; i++) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(i * 0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            if (!weakView || !weakView.window) return;
            [weakSelf limpiarNegroEnVista:weakView];
        });
    }
    UIView *container = [[UIView alloc] initWithFrame:view.bounds];
    container.tag = 9999; container.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    container.clipsToBounds = YES;
    container.userInteractionEnabled = NO;
    [view insertSubview:container atIndex:0];
    [view sendSubviewToBack:container];
    UIImageView *iv = [[UIImageView alloc] initWithFrame:container.bounds];
    iv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    iv.clipsToBounds = YES;
    iv.userInteractionEnabled = NO;
    if (modo == 0) iv.contentMode = UIViewContentModeScaleAspectFit;
    else if (modo == 1) iv.contentMode = UIViewContentModeScaleAspectFill;
    else iv.contentMode = UIViewContentModeScaleToFill;
    if (self.gifFrames.count > 1) {
        iv.animationImages = self.gifFrames;
        iv.animationDuration = self.gifDuracion / velocidad;
        iv.animationRepeatCount = 0;
        iv.image = self.gifFrames.firstObject;
        [iv startAnimating];
    } else { iv.image = img; }
    iv.alpha = opacidad;
    [container addSubview:iv];

    UIView *brilloV = [[UIView alloc] initWithFrame:container.bounds];
    brilloV.tag = 9997;
    brilloV.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    brilloV.userInteractionEnabled = NO;
    if (brillo > 1.0) brilloV.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:(brillo - 1.0) * 0.6];
    else brilloV.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:(1.0 - brillo) * 0.8];
    [container addSubview:brilloV];

    if (modo == 0) {
        UIImageView *back = [[UIImageView alloc] initWithFrame:container.bounds];
        back.image = img; back.contentMode = UIViewContentModeScaleAspectFill; back.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        back.userInteractionEnabled = NO;
        [container insertSubview:back atIndex:0];
        UIVisualEffectView *blurV = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
        blurV.frame = container.bounds; blurV.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        blurV.alpha = 0.9;
        blurV.userInteractionEnabled = NO;
        [container insertSubview:blurV atIndex:1];
    }
    if (blur > 0.01) {
        UIVisualEffectView *b = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
        b.frame = container.bounds; b.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight; b.alpha = blur * 0.7;
        b.userInteractionEnabled = NO;
        [container addSubview:b];
    }
    UIView *overlay = [[UIView alloc] initWithFrame:view.bounds];
    overlay.tag = 9998; overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    overlay.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:overlayA];
    overlay.userInteractionEnabled = NO;
    [view insertSubview:overlay atIndex:1];
    [view sendSubviewToBack:overlay];
    [view sendSubviewToBack:container];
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
- (BOOL)esAjustes:(UIViewController *)vc {
    NSString *cls = NSStringFromClass([vc class]);
    if ([cls containsString:@"Setting"] || [cls containsString:@"Profile"] || [cls containsString:@"Account"]) return YES;
    return NO;
}
- (void)restaurarBarraEscribir:(UIViewController *)vc {
    for (UIView *sub in vc.view.subviews) {
        if ([self esBarraEscribir:sub]) {
            sub.alpha = 1;
            sub.hidden = NO;
            for (UIView *s2 in sub.subviews) {
                if ([s2 isKindOfClass:[UIVisualEffectView class]]) continue;
                s2.alpha = 1;
                s2.hidden = NO;
            }
        }
    }
    if (vc.view.inputAccessoryView) {
        vc.view.inputAccessoryView.alpha = 1;
        vc.view.inputAccessoryView.hidden = NO;
    }
    [vc.view setNeedsLayout];
    [vc.view layoutIfNeeded];
}
- (void)aplicarFondoEn:(UIViewController *)vc {
    if (!vc.view) return;
    if (vc.isBeingDismissed || vc.isMovingFromParentViewController) return;
    if ([self esExcluido:vc]) {
        [self quitarFondoDe:vc];
        return;
    }
    if ([self esConversacion:vc]) {
        if ([self val:kKeyMostrarChatFondo def:0.0] > 0.5 && [self fondoChatActual]) {
            [self ponerGifEnChat:vc];
        } else {
            [self quitarFondoDe:vc];
        }
        [self restaurarBarraEscribir:vc];
        [self hacerBlurTransparenteEnChat:vc];
        return;
    }
    if ([vc isKindOfClass:[UITabBarController class]]) [self arreglarTabBar:((UITabBarController *)vc).tabBar];
    if (vc.tabBarController) [self arreglarTabBar:vc.tabBarController.tabBar];
    NSString *cls = NSStringFromClass([vc class]);
    if ([self esAjustes:vc]) {
        if ([self val:kKeyMostrarAjustes def:0.0] < 0.5) { [self quitarFondoDe:vc]; return; }
        UIImage *fA = [self fondoActual];
        if (fA) { [self ponerFondoEnVista:vc.view imagen:fA]; return; }
        return;
    }
    BOOL esArchivados = [cls containsString:@"Archiv"] || [cls containsString:@"Archive"];
    if (esArchivados) {
        if ([self val:kKeyMostrarArchivados def:1.0] < 0.5) { [self quitarFondoDe:vc]; return; }
        UIImage *fAr = [self fondoActual];
        if (fAr) { [self ponerFondoEnVista:vc.view imagen:fAr]; return; }
        return;
    }
    BOOL esStatus = [cls containsString:@"Status"] || [cls containsString:@"Update"] || [cls containsString:@"Story"];
    if (esStatus) {
        if ([self val:kKeyMostrarStatus def:1.0] < 0.5) { [self quitarFondoDe:vc]; return; }
        UIImage *fS = [self fondoActual];
        if (fS) { [self ponerFondoEnVista:vc.view imagen:fS]; return; }
        return;
    }
    BOOL esCalls = [cls containsString:@"Call"];
    if (esCalls) {
        if ([self val:kKeyMostrarCalls def:1.0] < 0.5) { [self quitarFondoDe:vc]; return; }
        UIImage *fC = [self fondoActual];
        if (fC) { [self ponerFondoEnVista:vc.view imagen:fC]; return; }
        return;
    }
    BOOL esChats = [cls containsString:@"Chat"] || [cls containsString:@"Main"] || [cls containsString:@"List"] || [cls containsString:@"Tab"];
    if (esChats) {
        if ([self val:kKeyMostrarChats def:1.0] < 0.5) { [self quitarFondoDe:vc]; return; }
        UIImage *fondo = [self fondoActual];
        if (!fondo) { [self quitarFondoDe:vc]; return; }
        [self ponerFondoEnVista:vc.view imagen:fondo];
        return;
    }
}
@end

static void agregarBotonSiEsAjustes(UIViewController *vc) {
    NSString *cls = NSStringFromClass([vc class]);
    NSMutableArray *actuales = [vc.navigationItem.rightBarButtonItems mutableCopy] ?: [NSMutableArray array];
    BOOL yaTiene = NO;
    for (UIBarButtonItem *item in actuales) if (item.tag == 8888) yaTiene = YES;
    BOOL nombreEsAjustes = [cls containsString:@"Setting"] || [cls containsString:@"Settings"];
    BOOL esTemas = [cls containsString:@"Appearance"] || [cls containsString:@"Theme"] || [cls containsString:@"Wallpaper"] || [cls containsString:@"ChatTheme"] || [cls containsString:@"Background"];
    BOOL esSubPantalla = [cls containsString:@"Event"] || [cls containsString:@"ProfileEdit"] || [cls containsString:@"AccountInfo"] || [cls containsString:@"Privacy"] || [cls containsString:@"Notification"] || [cls containsString:@"Storage"] || [cls containsString:@"Help"] || [cls containsString:@"Chat"] || [cls containsString:@"Call"] || [cls containsString:@"Status"] || [cls containsString:@"Avatar"] || [cls containsString:@"Sticker"] || [cls containsString:@"Backup"];
    if (esTemas) esSubPantalla = NO;
    BOOL esRaiz = YES;
    if (vc.navigationController) {
        if (vc.navigationController.viewControllers.count > 0) {
            if (vc.navigationController.viewControllers.firstObject != vc) esRaiz = NO;
        }
    }
    if (esTemas) esRaiz = YES;
    BOOL debeTenerBoton = (nombreEsAjustes || esTemas) && !esSubPantalla && esRaiz;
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
    objc_setAssociatedObject(btn, @"vc", vc, OBJC_ASSOCIATION_ASSIGN);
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
    __weak UIViewController *weakVC = vc;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (!weakVC) return;
        if (weakVC.isBeingDismissed || weakVC.isMovingFromParentViewController) return;
        agregarBotonSiEsAjustes(weakVC);
        [[FondoManager shared] aplicarFondoEn:weakVC];
        if ([weakVC isKindOfClass:[UITabBarController class]]) {
            for (UIViewController *h in ((UITabBarController *)weakVC).viewControllers) [[FondoManager shared] aplicarFondoEn:h];
        }
        if ([weakVC isKindOfClass:[UINavigationController class]]) {
            for (UIViewController *h in ((UINavigationController *)weakVC).viewControllers) [[FondoManager shared] aplicarFondoEn:h];
        }
    });
}
static void (*orig_tableReload)(id, SEL);
static void new_tableReload(id self, SEL _cmd) {
    orig_tableReload(self, _cmd);
    __weak UIView *weakTable = (UIView *)self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (!weakTable || !weakTable.window) return;
        UIView *v = weakTable;
        BOOL esChat = NO;
        UIView *p = v;
        while (p) {
            NSString *cn = NSStringFromClass([p class]);
            if ([cn containsString:@"Conversation"] || [cn containsString:@"Message"]) esChat = YES;
            p = p.superview;
            if (!p) break;
        }
        if (!esChat) {
            [[FondoManager shared] limpiarNegroEnVista:v];
            if (v.superview) [[FondoManager shared] limpiarNegroEnVista:v.superview];
        }
        if ([v isKindOfClass:[UITableView class]]) {
            ((UITableView *)v).backgroundColor = [UIColor clearColor];
            ((UITableView *)v).backgroundView = nil;
        }
        if ([v isKindOfClass:[UICollectionView class]]) {
            ((UICollectionView *)v).backgroundColor = [UIColor clearColor];
            ((UICollectionView *)v).backgroundView = nil;
        }
    });
}
static void (*orig_collReload)(id, SEL);
static void new_collReload(id self, SEL _cmd) {
    orig_collReload(self, _cmd);
    __weak UIView *weakColl = (UIView *)self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (!weakColl || !weakColl.window) return;
        UIView *v = weakColl;
        [[FondoManager shared] limpiarNegroEnVista:v];
        if (v.superview) [[FondoManager shared] limpiarNegroEnVista:v.superview];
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
