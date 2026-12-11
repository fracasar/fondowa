#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <PhotosUI/PhotosUI.h>

// Compatible con WhatsApp 26.48.76 / iOS 15.5+
@interface FondoManager : NSObject <UIImagePickerControllerDelegate, UINavigationControllerDelegate>
+ (instancetype)shared;
- (void)mostrarMenuDesde:(UIViewController *)vc;
- (void)aplicarFondoEn:(UIViewController *)vc;
- (UIImage *)fondoActual;
@property (nonatomic, strong) UIImage *imagenCache;
@end

@implementation FondoManager
+ (instancetype)shared {
    static FondoManager *s; static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [FondoManager new]; });
    return s;
}
- (NSString *)rutaGuardada {
    NSArray *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    return [docs[0] stringByAppendingPathComponent:@"fondo_custom.dat"];
}
- (UIImage *)fondoActual {
    if (self.imagenCache) return self.imagenCache;
    NSData *data = [NSData dataWithContentsOfFile:[self rutaGuardada]];
    if (!data) return nil;
    CGImageSourceRef src = CGImageSourceCreateWithData((__bridge CFDataRef)data, NULL);
    if (!src) return [UIImage imageWithData:data];
    size_t count = CGImageSourceGetCount(src);
    if (count <= 1) { CFRelease(src); return [UIImage imageWithData:data]; }
    NSMutableArray *frames = [NSMutableArray array];
    NSTimeInterval total = 0;
    for (size_t i = 0; i < count; i++) {
        CGImageRef cg = CGImageSourceCreateImageAtIndex(src, i, NULL);
        if (cg) {
            [frames addObject:[UIImage imageWithCGImage:cg]]; CFRelease(cg);
            CFDictionaryRef props = CGImageSourceCopyPropertiesAtIndex(src, i, NULL);
            NSDictionary *gif = (__bridge NSDictionary *)CFDictionaryGetValue(props, kCGImagePropertyGIFDictionary);
            NSNumber *delay = gif[(NSString *)kCGImagePropertyGIFDelayTime];
            total += delay ? delay.doubleValue : 0.1;
            if (props) CFRelease(props);
        }
    }
    CFRelease(src);
    UIImage *anim = [UIImage animatedImageWithImages:frames duration:total];
    self.imagenCache = anim; return anim;
}
- (void)guardarImagen:(UIImage *)img dataOriginal:(NSData *)data {
    NSData *guardar = data ?: UIImageJPEGRepresentation(img, 0.9);
    [guardar writeToFile:[self rutaGuardada] atomically:YES];
    self.imagenCache = img;
    [[NSNotificationCenter defaultCenter] postNotificationName:@"FondoWA_Cambio" object:nil];
}
- (void)mostrarMenuDesde:(UIViewController *)vc {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Fondo Animado - WhatsApp 26.48.76" message:@"Elige fondo para Chats, Llamadas y Estados" preferredStyle:UIAlertControllerStyleActionSheet];
    [alert addAction:[UIAlertAction actionWithTitle:@"Elegir de Galería (Foto o GIF)" style:UIAlertActionStyleDefault handler:^(UIAlertAction *_) {
        UIImagePickerController *picker = [UIImagePickerController new];
        picker.delegate = self; picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
        objc_setAssociatedObject(picker, @"vcOrigen", vc, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [vc presentViewController:picker animated:YES completion:nil];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Quitar fondo" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *_) {
        [[NSFileManager defaultManager] removeItemAtPath:[self rutaGuardada] error:nil];
        self.imagenCache = nil;
        [[NSNotificationCenter defaultCenter] postNotificationName:@"FondoWA_Cambio" object:nil];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    if (alert.popoverPresentationController) {
        alert.popoverPresentationController.sourceView = vc.view;
        alert.popoverPresentationController.sourceRect = CGRectMake(vc.view.bounds.size.width/2, vc.view.bounds.size.height/2, 1, 1);
    }
    [vc presentViewController:alert animated:YES completion:nil];
}
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary<NSString *,id> *)info {
    NSData *data = nil;
    if (info[UIImagePickerControllerImageURL]) data = [NSData dataWithContentsOfURL:info[UIImagePickerControllerImageURL]];
    UIImage *img = info[UIImagePickerControllerOriginalImage];
    if (img) [self guardarImagen:img dataOriginal:data];
    [picker dismissViewControllerAnimated:YES completion:nil];
}
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker { [picker dismissViewControllerAnimated:YES completion:nil]; }
- (void)aplicarFondoEn:(UIViewController *)vc {
    if (!vc.view) return;
    UIImage *fondo = [self fondoActual];
    UIView *viejo = [vc.view viewWithTag:9999];
    UIView *viejoOverlay = [vc.view viewWithTag:9998];
    if (!fondo) { [viejo removeFromSuperview]; [viejoOverlay removeFromSuperview]; return; }
    if (viejo) { ((UIImageView *)viejo).image = fondo; return; }
    for (UIView *sub in vc.view.subviews) {
        if ([sub isKindOfClass:[UITableView class]] || [sub isKindOfClass:[UICollectionView class]]) {
            if ([sub isKindOfClass:[UITableView class]]) {
                ((UITableView *)sub).backgroundView = nil;
                ((UITableView *)sub).backgroundColor = [UIColor clearColor];
                ((UITableView *)sub).separatorColor = [[UIColor whiteColor] colorWithAlphaComponent:0.15];
            } else { ((UICollectionView *)sub).backgroundColor = [UIColor clearColor]; }
            UIImageView *iv = [[UIImageView alloc] initWithFrame:vc.view.bounds];
            iv.tag = 9999; iv.image = fondo; iv.contentMode = UIViewContentModeScaleAspectFill;
            iv.clipsToBounds = YES; iv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            [vc.view insertSubview:iv atIndex:0];
            UIView *overlay = [[UIView alloc] initWithFrame:vc.view.bounds];
            overlay.tag = 9998; overlay.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.30];
            overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            [vc.view insertSubview:overlay atIndex:1];
            break;
        }
    }
}
@end

@interface FondoManager (Boton) - (void)botonPresionado:(UIButton *)sender; @end
@implementation FondoManager (Boton)
- (void)botonPresionado:(UIButton *)sender {
    UIViewController *vc = objc_getAssociatedObject(sender, @"vc");
    if (vc) [self mostrarMenuDesde:vc];
}
@end

static void agregarBotonSiEsAjustes(UIViewController *vc) {
    NSString *cls = NSStringFromClass([vc class]);
    BOOL esAjustes = [cls containsString:@"Setting"] || [cls containsString:@"Profile"] || [cls containsString:@"Account"];
    if (!esAjustes) return;
    if ([vc.view viewWithTag:8888]) return;
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.tag = 8888;
    [btn setTitle:@"🎨 Fondo Animado - Cambiar" forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    btn.backgroundColor = [[UIColor systemGreenColor] colorWithAlphaComponent:0.15];
    btn.layer.cornerRadius = 12;
    btn.frame = CGRectMake(16, 110, vc.view.bounds.size.width - 32, 48);
    btn.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [btn addTarget:[FondoManager shared] action:@selector(botonPresionado:) forControlEvents:UIControlEventTouchUpInside];
    objc_setAssociatedObject(btn, @"vc", vc, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [vc.view addSubview:btn];
}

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
