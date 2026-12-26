// The app's own screens. Until all is set up they lead through it, one thing at a time: Steam from Valve, then what unlocks the app. On iOS 27 that is
// the app's own helper (Unlock.m), for which the iPhone is paired with the app once and a VPN app leads back to the iPhone itself; StikDebug does it
// otherwise. After that there is one screen, with the options and the button that unlocks the app and starts Steam.
#import "Unlock.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

typedef void (^Tell)(double part);
extern bool shell_unlocked(void), valve_here(void), valve_download(Tell), windows_here(void), windows_download(Tell);
extern void valve_forget(void);
extern NSString *valve_use(NSString *steam), *shell_start(UIWindow *, NSString *valve);
extern void shell_notes(void), shell_note(const char *fmt, ...), shell_leave_debugger(void);
extern const char *shell_last_note(void);
extern NSArray<NSString *> *own_games(void);  // OwnGames.m
extern void own_game_add(UIViewController *on, void (^said)(NSString *what, bool busy)), own_game_remove(NSString *name);
extern NSString *shell_device(void);

#define SAVED NSUserDefaults.standardUserDefaults
static NSString *const STIKDEBUG_PAGE = @"https://github.com/StikDebug/StikDebug", *const VPN_PAGE = @"https://apps.apple.com/app/clash-mi/id6744321968";
static NSString *const VPN_PROFILE = @"clashmi://install-config?url=https%3A%2F%2Fraw.githubusercontent.com%2FMegiddo-Cmd%2FAirDeck%2Fmain%2Fapp%2Floopback.yaml&name=AirDeck.yaml";
static NSString *const NOT_PAIRED = @"The iPhone does not know AirDeck any more. Pair it again.";
static void open_page(NSString *url) { [UIApplication.sharedApplication openURL:[NSURL URLWithString:url] options:@{} completionHandler:nil]; }
static bool can_open(NSString *url) { return [UIApplication.sharedApplication canOpenURL:[NSURL URLWithString:url]]; }

// The screen Steam is shown on
@interface Screen : UIViewController
@end
@implementation Screen
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskLandscape; }
- (BOOL)prefersStatusBarHidden { return YES; }
- (BOOL)prefersHomeIndicatorAutoHidden { return YES; }
@end

// What the screens are made of

static UIColor *rgb(int c) { return [UIColor colorWithRed:(c >> 16) / 255. green:(c >> 8 & 255) / 255. blue:(c & 255) / 255. alpha:1]; }
#define BACK rgb(0x0A0B0D)
#define CARD rgb(0x121417)
static UIColor *accent(void) {
    switch ([NSUserDefaults.standardUserDefaults integerForKey:@"launcherAccent"]) {
        case 1: return rgb(0xA88BFA);
        case 2: return rgb(0x4CD37F);
        case 3: return rgb(0xFFB84D);
        default: return rgb(0x1A9FFF);
    }
}
#define BLUE accent()
#define GOOD rgb(0x4CD37F)
#define AMBER rgb(0xFFB84D)
#define SOFT rgb(0x9AA3AF)

static UILabel *text(NSString *what, CGFloat size, UIFontWeight weight, UIColor *color) {
    UILabel *l = [UILabel new];
    l.text = what; l.textColor = color; l.font = [UIFont systemFontOfSize:size weight:weight]; l.numberOfLines = 0;
    return l;
}
static UIStackView *stack(UILayoutConstraintAxis axis, CGFloat space, NSArray<UIView *> *views) {
    UIStackView *s = [[UIStackView alloc] initWithArrangedSubviews:views];
    s.axis = axis; s.spacing = space;
    if (axis == UILayoutConstraintAxisHorizontal) s.alignment = UIStackViewAlignmentCenter;
    return s;
}
static UIImageView *symbol(NSString *name, CGFloat size, UIColor *color) {
    UIImageView *v = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:name withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:size weight:UIImageSymbolWeightMedium]]];
    v.tintColor = color; v.contentMode = UIViewContentModeCenter;
    [v setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [v setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    return v;
}
static UIView *sized(UIView *v, CGFloat w, CGFloat h) {
    [v.widthAnchor constraintEqualToConstant:w].active = YES;
    if (h) [v.heightAnchor constraintEqualToConstant:h].active = YES;
    return v;
}
static UIView *logo(CGFloat size) {
    UIImageView *v = [[UIImageView alloc] initWithImage:[UIImage imageWithContentsOfFile:[NSBundle.mainBundle pathForResource:@"logo" ofType:@"png"]]];
    v.contentMode = UIViewContentModeScaleAspectFit;
    return sized(v, size, size);
}
static UIView *gamePlaceholderCard(UIColor *fill) {
    UIView *tile = [UIView new];
    tile.backgroundColor = fill;
    tile.layer.cornerRadius = 13;
    tile.layer.borderWidth = 1;
    tile.layer.borderColor = [UIColor colorWithWhite:1 alpha:.16].CGColor;
    tile.clipsToBounds = YES;
    UIImageView *glyph = symbol(@"gamecontroller.fill", 26, [UIColor colorWithWhite:1 alpha:.24]);
    UIView *longBar = [UIView new], *shortBar = [UIView new];
    longBar.backgroundColor = shortBar.backgroundColor = [UIColor colorWithWhite:1 alpha:.18];
    longBar.layer.cornerRadius = shortBar.layer.cornerRadius = 2;
    glyph.translatesAutoresizingMaskIntoConstraints = NO;
    longBar.translatesAutoresizingMaskIntoConstraints = NO;
    shortBar.translatesAutoresizingMaskIntoConstraints = NO;
    [tile addSubview:glyph]; [tile addSubview:longBar]; [tile addSubview:shortBar];
    [NSLayoutConstraint activateConstraints:@[
        [glyph.centerXAnchor constraintEqualToAnchor:tile.centerXAnchor], [glyph.centerYAnchor constraintEqualToAnchor:tile.centerYAnchor constant:-5],
        [longBar.leadingAnchor constraintEqualToAnchor:tile.leadingAnchor constant:12], [longBar.bottomAnchor constraintEqualToAnchor:tile.bottomAnchor constant:-12],
        [longBar.widthAnchor constraintEqualToAnchor:tile.widthAnchor multiplier:.38], [longBar.heightAnchor constraintEqualToConstant:4],
        [shortBar.leadingAnchor constraintEqualToAnchor:longBar.trailingAnchor constant:6], [shortBar.centerYAnchor constraintEqualToAnchor:longBar.centerYAnchor],
        [shortBar.widthAnchor constraintEqualToAnchor:tile.widthAnchor multiplier:.18], [shortBar.heightAnchor constraintEqualToConstant:4],
    ]];
    return tile;
}
// Rows on one surface, with a line between them
static UIView *card(NSArray<UIView *> *rows) {
    UIStackView *s = stack(UILayoutConstraintAxisVertical, 0, @[]);
    s.backgroundColor = CARD; s.layer.cornerRadius = 16; s.clipsToBounds = YES;
    for (UIView *row in rows) {
        if (row != rows.firstObject) {
            UIView *line = [UIView new], *inset = [UIView new];
            line.backgroundColor = [UIColor colorWithWhite:1 alpha:.07]; line.translatesAutoresizingMaskIntoConstraints = NO;
            [inset addSubview:line];
            [NSLayoutConstraint activateConstraints:@[[inset.heightAnchor constraintEqualToConstant:1], [line.heightAnchor constraintEqualToAnchor:inset.heightAnchor],
                [line.leadingAnchor constraintEqualToAnchor:inset.leadingAnchor constant:16], [line.trailingAnchor constraintEqualToAnchor:inset.trailingAnchor]]];
            [s addArrangedSubview:inset];
        }
        [s addArrangedSubview:row];
    }
    return s;
}
static UIStackView *row(UIView *before, NSString *title, NSString *detail, UIView *after) {
    UIStackView *words = stack(UILayoutConstraintAxisVertical, 2, @[text(title, 16, UIFontWeightRegular, UIColor.whiteColor)]);
    if (detail) [words addArrangedSubview:text(detail, 13, UIFontWeightRegular, SOFT)];
    UIStackView *s = stack(UILayoutConstraintAxisHorizontal, 14, @[words]);
    if (before) [s insertArrangedSubview:sized(before, 28, 0) atIndex:0];
    if (after) {
        [after setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        [after setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        [s addArrangedSubview:after];
    }
    s.layoutMarginsRelativeArrangement = YES; s.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(11, 16, 11, 16);
    [s.heightAnchor constraintGreaterThanOrEqualToConstant:52].active = YES;
    return s;
}
static UIView *step(int number, NSString *title, NSString *detail, bool done) {
    return row(symbol(done ? @"checkmark.circle.fill" : [NSString stringWithFormat:@"%d.circle.fill", number], 22, done ? GOOD : BLUE), title, detail, nil);
}
static UISwitch *toggle(NSString *key) {
    UISwitch *s = [UISwitch new];
    s.on = [SAVED boolForKey:key]; s.onTintColor = BLUE;
    __weak UISwitch *me = s;
    [s addAction:[UIAction actionWithHandler:^(UIAction *a) {
        [SAVED setBool:me.on forKey:key];
        if ([key isEqualToString:@"controlsInSteam"]) [NSNotificationCenter.defaultCenter postNotificationName:@"AirDeckControlsVisibilityChanged" object:nil];
    }] forControlEvents:UIControlEventValueChanged];
    return s;
}
static UIButton *menu(NSArray<UIMenuElement *> *children) {
    UIButtonConfiguration *look = UIButtonConfiguration.plainButtonConfiguration;
    look.baseForegroundColor = SOFT; look.contentInsets = NSDirectionalEdgeInsetsMake(6, 0, 6, 0);
    UIButton *b = [UIButton buttonWithConfiguration:look primaryAction:nil];
    b.menu = [UIMenu menuWithTitle:@"" children:children];
    b.showsMenuAsPrimaryAction = YES; b.changesSelectionAsPrimaryAction = YES;
    return b;
}
static void pressMotion(UIButton *button) {
    button.layer.cornerRadius = 14;
    __weak UIButton *weakButton = button;
    [button addAction:[UIAction actionWithHandler:^(UIAction *action) {
        if (UIAccessibilityIsReduceMotionEnabled()) return;
        [UIView animateWithDuration:.12 delay:0 options:UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionBeginFromCurrentState animations:^{
            weakButton.transform = CGAffineTransformMakeScale(.96, .96);
        } completion:nil];
    }] forControlEvents:UIControlEventTouchDown];
    for (NSNumber *event in @[@(UIControlEventTouchUpInside), @(UIControlEventTouchUpOutside), @(UIControlEventTouchCancel), @(UIControlEventTouchDragExit)]) {
        [button addAction:[UIAction actionWithHandler:^(UIAction *action) {
            if (UIAccessibilityIsReduceMotionEnabled()) return;
            [UIView animateWithDuration:.22 delay:0 usingSpringWithDamping:.72 initialSpringVelocity:.2
                                 options:UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionBeginFromCurrentState
                              animations:^{ weakButton.transform = CGAffineTransformIdentity; } completion:nil];
        }] forControlEvents:event.unsignedIntegerValue];
    }
}
static UIButton *pick(NSString *key, NSArray<NSString *> *names, NSArray<NSNumber *> *values) {
    NSMutableArray *all = [NSMutableArray new];
    for (NSUInteger i = 0; i < names.count; i++) {
        UIAction *a = [UIAction actionWithTitle:names[i] image:nil identifier:nil handler:^(UIAction *x) { [SAVED setFloat:values[i].floatValue forKey:key]; }];
        a.state = fabsf([SAVED floatForKey:key] - values[i].floatValue) < .01 ? UIMenuElementStateOn : UIMenuElementStateOff;
        [all addObject:a];
    }
    return menu(all);
}

typedef enum { STEAM, PAIR, VPN, STIKDEBUG, HOME } Page;

// DroidDeck NavTabs.ALL (ui/NavTabs.kt): the full tab order. DEFAULT_SHELVED tabs live under
// "More", DEFAULT_HIDDEN start hidden, and "setup" can never be hidden. The user's order,
// shelved and hidden sets persist in NSUserDefaults (SessionPrefs on Android).
static NSArray<NSString *> *const FRONTEND_TABS = @[
    @"steam", @"desktop", @"games", @"frozen", @"downloads", @"setup", @"updates", @"stores", @"recomps",
    @"soundtracks", @"components", @"files", @"storage", @"sync", @"decky", @"boot-movies", @"npu",
    @"companions", @"nexus", @"android-apps", @"agent",
];
static NSArray<NSString *> *airdeck_tab_order(void) {  // NavTabs.arrange()
    NSMutableArray *out = [NSMutableArray new];
    for (NSString *k in [SAVED arrayForKey:@"navTabOrder"] ?: @[]) if ([FRONTEND_TABS containsObject:k] && ![out containsObject:k]) [out addObject:k];
    for (NSString *k in FRONTEND_TABS) {
        if ([out containsObject:k]) continue;
        NSString *before = nil;
        for (NSString *prev in [FRONTEND_TABS subarrayWithRange:NSMakeRange(0, [FRONTEND_TABS indexOfObject:k])]) if ([out containsObject:prev]) before = prev;
        if (before) [out insertObject:k atIndex:[out indexOfObject:before] + 1]; else [out insertObject:k atIndex:0];
    }
    return out;
}
static NSSet<NSString *> *airdeck_tab_shelved(void) {
    NSArray *saved = [SAVED arrayForKey:@"navTabShelved"];
    NSSet *dflt = [NSSet setWithArray:@[@"frozen", @"stores", @"recomps", @"soundtracks", @"components", @"files", @"storage", @"sync", @"decky", @"boot-movies", @"npu", @"companions", @"nexus", @"agent"]];
    NSMutableSet *shelved = [(saved ? [NSSet setWithArray:saved] : dflt) mutableCopy]; [shelved intersectSet:[NSSet setWithArray:FRONTEND_TABS]]; return shelved;
}
static NSSet<NSString *> *airdeck_tab_hidden(void) {
    NSArray *saved = [SAVED arrayForKey:@"navTabHidden"];
    NSSet *dflt = [NSSet setWithArray:@[@"android-apps", @"agent"]];
    NSMutableSet *h = [(saved ? [NSSet setWithArray:saved] : dflt) mutableCopy]; [h intersectSet:[NSSet setWithArray:FRONTEND_TABS]];
    [h removeObject:@"setup"];  // NavTabs.hideable: setup is never hidden
    return h;
}
static NSString *airdeck_tab_place(NSString *key) {  // TabPlace: BAR / MORE(shelved) / HIDDEN
    if ([airdeck_tab_hidden() containsObject:key]) return @"hidden";
    return [airdeck_tab_shelved() containsObject:key] ? @"more" : @"bar";
}
static NSArray<NSString *> *airdeck_listed_tabs(void) {  // order minus hidden (NavTabs.listed)
    NSMutableSet *hidden = [airdeck_tab_hidden() mutableCopy];
    return [airdeck_tab_order() filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSString *k, NSDictionary *b) { return ![hidden containsObject:k]; }]];
}
static NSArray<NSString *> *airdeck_bar_tabs(void) {
    NSMutableSet *shelved = [airdeck_tab_shelved() mutableCopy];
    return [airdeck_listed_tabs() filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSString *k, NSDictionary *b) { return ![shelved containsObject:k]; }]];
}
static NSArray<NSString *> *airdeck_more_tabs(void) {
    NSMutableSet *shelved = [airdeck_tab_shelved() mutableCopy];
    return [airdeck_listed_tabs() filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSString *k, NSDictionary *b) { return [shelved containsObject:k]; }]];
}
static void airdeck_save_tabs(NSArray *order, NSSet *shelved, NSSet *hidden) {  // NavTabs.rearrange persistence
    [SAVED setObject:order forKey:@"navTabOrder"];
    [SAVED setObject:shelved.allObjects forKey:@"navTabShelved"];
    [SAVED setObject:hidden.allObjects forKey:@"navTabHidden"];
}
// DroidDeck FrontEndRail.railLabelIcon(), as SF Symbols.
static NSDictionary<NSString *, NSArray<NSString *> *> *airdeck_tab_defs(void) {
    return @{
        @"steam": @[@"Steam", @"gamecontroller.fill"], @"desktop": @[@"Desktop", @"desktopcomputer"],
        @"games": @[@"Games", @"square.grid.2x2.fill"], @"frozen": @[@"Frozen", @"snowflake"],
        @"downloads": @[@"Downloads", @"arrow.down.circle.fill"], @"setup": @[@"Setup", @"gearshape.fill"],
        @"updates": @[@"Updates", @"arrow.triangle.2.circlepath"], @"stores": @[@"Stores", @"tag.fill"],
        @"recomps": @[@"Recommendations", @"sparkles"], @"soundtracks": @[@"Soundtracks", @"music.note.list"],
        @"components": @[@"Components", @"shippingbox.fill"], @"files": @[@"Files", @"folder.fill"],
        @"storage": @[@"Storage", @"internaldrive.fill"], @"sync": @[@"Sync", @"arrow.left.arrow.right"],
        @"decky": @[@"Decky", @"puzzlepiece.fill"], @"boot-movies": @[@"Boot movies", @"movieclapper.fill"],
        @"npu": @[@"NPU", @"cpu.fill"], @"companions": @[@"Companions", @"person.2.fill"],
        @"nexus": @[@"Nexus", @"wrench.and.screwdriver.fill"], @"android-apps": @[@"Android apps", @"square.grid.3x3.fill"],
        @"agent": @[@"Agent", @"terminal.fill"], @"more": @[@"More", @"ellipsis"],
    };
}
static NSString *airdeck_tab_title(NSString *key) { NSArray *d = airdeck_tab_defs()[key]; return d ? d[0] : key; }
static NSString *airdeck_tab_symbol(NSString *key) { NSArray *d = airdeck_tab_defs()[key]; return d ? d[1] : @"circle.fill"; }

// --- Steam library on iOS: <Application Support>/home/Steam (App.m lay_out), parsed like
// DroidDeck Library.kt: steamapps/libraryfolders.vdf for libraries, appmanifest_<id>.acf per game.
static NSString *airdeck_steam_root(void) {
    return [NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES)[0] stringByAppendingPathComponent:@"home/Steam"];
}
static NSArray<NSString *> *airdeck_steam_libraries(void) {
    NSMutableArray *libs = [NSMutableArray arrayWithObject:airdeck_steam_root()];
    NSString *text = [NSString stringWithContentsOfFile:[airdeck_steam_root() stringByAppendingPathComponent:@"steamapps/libraryfolders.vdf"] encoding:NSUTF8StringEncoding error:nil];
    if (text.length) {
        NSScanner *sc = [NSScanner scannerWithString:text]; NSString *w = nil, *prev = nil;
        while (!sc.isAtEnd) {
            [sc scanUpToString:@"\"" intoString:nil]; if (![sc scanString:@"\"" intoString:nil]) break;
            [sc scanString:@"\"" intoString:nil]; [sc scanUpToString:@"\"" intoString:&w]; [sc scanString:@"\"" intoString:nil];
            if ([prev isEqualToString:@"path"] && w.length && ![libs containsObject:w]) [libs addObject:w];
            prev = w;
        }
    }
    return libs;
}
static NSDictionary *airdeck_parse_acf(NSString *path) {  // "key" "value" pairs, as ValveUpdate reads its list
    NSString *text = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
    NSMutableDictionary *out = [NSMutableDictionary new];
    if (!text.length) return out;
    NSScanner *sc = [NSScanner scannerWithString:text]; NSString *w = nil, *prev = nil;
    while (!sc.isAtEnd) {
        [sc scanUpToString:@"\"" intoString:nil]; if (![sc scanString:@"\"" intoString:nil]) break;
        [sc scanString:@"\"" intoString:nil]; [sc scanUpToString:@"\"" intoString:&w]; [sc scanString:@"\"" intoString:nil];
        if (prev.length && w.length) out[prev] = w;
        prev = w;
    }
    return out;
}
static NSArray<NSDictionary *> *airdeck_steam_games(void) {
    NSMutableArray *games = [NSMutableArray new];
    for (NSString *lib in airdeck_steam_libraries()) {
        NSString *apps = [lib stringByAppendingPathComponent:@"steamapps"];
        for (NSString *f in [NSFileManager.defaultManager contentsOfDirectoryAtPath:apps error:nil]) {
            if (!([f hasPrefix:@"appmanifest_"] && [f hasSuffix:@".acf"])) continue;
            NSString *appid = [[f stringByDeletingPathExtension] substringFromIndex:[@"appmanifest_" length]];
            NSDictionary *acf = airdeck_parse_acf([apps stringByAppendingPathComponent:f]);
            long long state = [acf[@"StateFlags"] longLongValue];
            [games addObject:@{@"appid": appid, @"name": acf[@"name"] ?: appid, @"installdir": acf[@"installdir"] ?: @"",
                @"installed": @((state & 4) != 0), @"state": @(state), @"size": @([acf[@"SizeOnDisk"] longLongValue]),
                @"downloaded": @([acf[@"BytesDownloaded"] longLongValue]), @"toDownload": @([acf[@"BytesToDownload"] longLongValue])}];
        }
    }
    [games sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) { return [a[@"name"] localizedCaseInsensitiveCompare:b[@"name"]]; }];
    return games;
}
// --- Cover art: DroidDeck AddedGameArt/SteamStore CDN slots (library_600x900 / header / library_hero),
// downloaded once and cached in Caches/airdeck-covers; the placeholder only shows until art arrives.
static NSString *airdeck_cover_file(NSString *slot) {
    return [slot isEqualToString:@"wide"] ? @"header.jpg" : [slot isEqualToString:@"hero"] ? @"library_hero.jpg" : @"library_600x900.jpg";
}
static NSString *airdeck_cover_url(NSString *appid, NSString *slot, BOOL akamai) {
    return [NSString stringWithFormat:@"https://%@.steamstatic.com/steam/apps/%@/%@", akamai ? @"shared.akamai" : @"cdn.cloudflare", appid, airdeck_cover_file(slot)];
}
static NSString *airdeck_cover_cache(NSString *appid, NSString *slot) {
    NSString *dir = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES)[0] stringByAppendingPathComponent:@"airdeck-covers"];
    [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return [dir stringByAppendingPathComponent:[NSString stringWithFormat:@"%@-%@.jpg", appid, slot]];
}
static void airdeck_load_cover(UIImageView *view, NSString *appid, NSString *slot) {
    if (!appid.length) return;
    NSString *cache = airdeck_cover_cache(appid, slot);
    UIImage *img = [UIImage imageWithContentsOfFile:cache];
    if (img) { view.image = img; return; }
    // No self-referential block: fetch is only valid once copied to the heap, so a block
    // calling itself during its own initialization dereferences an uncopied stack block
    // and crashes. Try the Cloudflare CDN, then fall back to Akamai explicitly.
    void (^download)(NSURL *, void (^)(NSData *, NSURLResponse *, NSError *)) = ^(NSURL *url, void (^done)(NSData *, NSURLResponse *, NSError *)) {
        [[NSURLSession.sharedSession dataTaskWithURL:url completionHandler:done] resume];
    };
    __weak UIImageView *weakView = view;
    void (^got)(NSData *, NSURLResponse *, NSError *) = ^(NSData *data, NSURLResponse *resp, NSError *e) {
        if (e || !data.length || ((NSHTTPURLResponse *)resp).statusCode != 200) return;
        [data writeToFile:cache atomically:YES];
        UIImage *i = [UIImage imageWithData:data];
        if (i) dispatch_async(dispatch_get_main_queue(), ^{ if (weakView) weakView.image = i; });
    };
    __block void (^tryAkamai)(NSData *, NSURLResponse *, NSError *) = ^(NSData *data, NSURLResponse *resp, NSError *e) { got(data, resp, e); };
    void (^tryCloudflare)(NSData *, NSURLResponse *, NSError *) = ^(NSData *data, NSURLResponse *resp, NSError *e) {
        if (e || !data.length || ((NSHTTPURLResponse *)resp).statusCode != 200) download([NSURL URLWithString:airdeck_cover_url(appid, slot, YES)], tryAkamai);
        else got(data, resp, e);
    };
    download([NSURL URLWithString:airdeck_cover_url(appid, slot, NO)], tryCloudflare);
}
static long long airdeck_folder_size(NSString *path) {
    long long total = 0;
    NSDirectoryEnumerator *en = [NSFileManager.defaultManager enumeratorAtPath:path];
    for (NSString *f in en) {
        if (en.fileAttributes.fileType == NSFileTypeRegular) total += en.fileAttributes.fileSize;
        if (total > (1LL << 33)) break;
    }
    return total;
}
static NSString *airdeck_bytes(long long n) { return [NSByteCountFormatter stringFromByteCount:n countStyle:NSByteCountFormatterCountStyleFile]; }
// One library tile (DroidDeck LibraryPage cover cards): real Steam art over a tinted placeholder.
static UIView *airdeck_game_card(NSDictionary *game, BOOL wide) {
    static int palette[] = {0x62676F, 0x555A62, 0x6A6F76, 0x4F545B, 0x575C63, 0x686D74, 0x51565D, 0x60656D, 0x565B62, 0x686D74, 0x52575E};
    NSString *appid = game[@"appid"] ?: @"", *name = game[@"name"] ?: appid;
    UIView *tile = [UIView new];
    tile.backgroundColor = rgb(palette[appid.hash % 11]);
    tile.layer.cornerRadius = 13; tile.layer.borderWidth = 1; tile.layer.borderColor = [UIColor colorWithWhite:1 alpha:.16].CGColor; tile.clipsToBounds = YES;
    UIImageView *glyph = symbol(@"gamecontroller.fill", 26, [UIColor colorWithWhite:1 alpha:.24]);
    glyph.translatesAutoresizingMaskIntoConstraints = NO;
    [tile addSubview:glyph];
    UIImageView *img = [UIImageView new];
    img.contentMode = UIViewContentModeScaleAspectFill; img.clipsToBounds = YES; img.translatesAutoresizingMaskIntoConstraints = NO;
    [tile addSubview:img];
    airdeck_load_cover(img, appid, wide ? @"wide" : @"cover");
    UILabel *label = text(name, 12, UIFontWeightSemibold, UIColor.whiteColor);
    label.numberOfLines = 2; label.translatesAutoresizingMaskIntoConstraints = NO;
    [tile addSubview:label];
    NSLayoutConstraint *aspect = [tile.widthAnchor constraintEqualToAnchor:tile.heightAnchor multiplier:wide ? 460.0 / 215.0 : 600.0 / 900.0];
    aspect.priority = UILayoutPriorityDefaultHigh - 1;  // the hero mosaic sets an explicit size instead
    [NSLayoutConstraint activateConstraints:@[
        [glyph.centerXAnchor constraintEqualToAnchor:tile.centerXAnchor], [glyph.centerYAnchor constraintEqualToAnchor:tile.centerYAnchor],
        [img.leadingAnchor constraintEqualToAnchor:tile.leadingAnchor], [img.trailingAnchor constraintEqualToAnchor:tile.trailingAnchor],
        [img.topAnchor constraintEqualToAnchor:tile.topAnchor], [img.bottomAnchor constraintEqualToAnchor:tile.bottomAnchor],
        [label.leadingAnchor constraintEqualToAnchor:tile.leadingAnchor constant:8], [label.trailingAnchor constraintEqualToAnchor:tile.trailingAnchor constant:-8],
        [label.bottomAnchor constraintEqualToAnchor:tile.bottomAnchor constant:-8], aspect,
    ]];
    return tile;
}
static UIView *airdeck_steam_grid(NSArray<NSDictionary *> *games, NSString *search) {  // LibraryPage grid: 3 across
    UIStackView *grid = stack(UILayoutConstraintAxisVertical, 12, @[]);
    NSArray *filtered = games;
    if (search.length) filtered = [games filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSDictionary *g, NSDictionary *b) { return [g[@"name"] rangeOfString:search options:NSCaseInsensitiveSearch].location != NSNotFound; }]];
    if (!filtered.count) {
        [grid addArrangedSubview:row(symbol(@"gamecontroller", 20, BLUE), @"No games found", @"Install a game in Steam, or clear the search.", nil)];
        return grid;
    }
    for (NSUInteger i = 0; i < filtered.count; i += 3) {
        UIStackView *r = stack(UILayoutConstraintAxisHorizontal, 12, @[]);
        r.distribution = UIStackViewDistributionFillEqually;
        NSUInteger n = MIN(3, filtered.count - i);
        for (NSUInteger j = 0; j < n; j++) [r addArrangedSubview:airdeck_game_card(filtered[i + j], NO)];
        for (NSUInteger j = n; j < 3; j++) [r addArrangedSubview:[UIView new]];
        [grid addArrangedSubview:r];
    }
    return grid;
}

@interface Setup : UIViewController <UIGestureRecognizerDelegate, UITextFieldDelegate>
@property(nonatomic) UIScrollView *scroll;
@property(nonatomic) UIStackView *content, *bottom;
@property(nonatomic) NSLayoutConstraint *contentWidth;
@property(nonatomic) UIView *splash;
@property(nonatomic) UILabel *doing, *amount;  // what is being done while Steam starts, and how far the download is
@property(nonatomic) UIProgressView *bar;
@property(nonatomic) NSString *problem, *drawn, *copied, *selectedTab, *searchText;
@property(nonatomic) NSInteger pageSwipeDir;  // PageSwipe.direction: last swipe step (+1/-1), 0 for taps
@property(nonatomic) UIStackView *drawing;
@property(nonatomic) NSTimer *watch;
@property(nonatomic) int vpn;  // 1 on, 0 off, -1 not known yet
@property(nonatomic) bool busy, copying, started, starting, asking, broken, looking;
@end
@implementation Setup
// Setup stays upright; the dashboard can rotate, and Steam stays landscape.
- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    // The dashboard (HOME) follows the device: rotate freely between portrait and both
    // landscapes. Only while Steam itself is starting is the screen held landscape.
    // The setup flow stays portrait so its 520pt column is not stretched sideways.
    if (self.starting) return UIInterfaceOrientationMaskLandscape;
    if ([self page] == HOME) return UIInterfaceOrientationMaskAll;
    return UIInterfaceOrientationMaskPortrait;
}
- (BOOL)prefersStatusBarHidden { return YES; }
- (BOOL)prefersHomeIndicatorAutoHidden { return self.starting; }

// LiveContainer may not ask about StikDebug, so there it is taken to be installed, and opening it tells
- (bool)stikdebug { return in_livecontainer() || can_open(@"stikdebug://"); }
// Whether the app unlocks itself: what the player chose, or else what is set up already
- (bool)own {
    NSNumber *chosen = [SAVED objectForKey:@"unlockItself"];
    return unlock_possible() && (chosen ? chosen.boolValue : unlock_paired() || ![self stikdebug]);
}
- (void)useOwn:(bool)own {
    [SAVED setBool:own forKey:@"unlockItself"];
    self.problem = nil;
    [self refresh];
}
- (Page)page {
    if (!valve_here() || !windows_here()) return STEAM;
    if (![self own]) return [self stikdebug] ? HOME : STIKDEBUG;
    if (!unlock_paired()) return PAIR;
    return [SAVED boolForKey:@"setUp"] && (self.vpn == 1 || can_open(@"clashmi://")) ? HOME : VPN;
}

- (instancetype)init {
    if ((self = [super init])) {
        self.selectedTab = @"steam";
        self.vpn = -1;
        // Never auto-start Steam on launch: the dashboard is shown first and the user
        // presses Play. (The old startAtOnce default forced the landscape splash and
        // launched Steam by itself, which read as "it starts on its own".)
        self.starting = NO;
    }
    return self;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = BACK;
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.scroll = [UIScrollView new];
    self.content = stack(UILayoutConstraintAxisVertical, 12, @[]);
    self.bottom = stack(UILayoutConstraintAxisVertical, 4, @[]);
    self.doing = text(@"Starting Steam", 15, UIFontWeightRegular, SOFT);
    UIActivityIndicatorView *turning = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    [turning startAnimating];
    UIImageView *throbber = (UIImageView *)logo(88);
    if (!UIAccessibilityIsReduceMotionEnabled()) {
        CABasicAnimation *breath = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
        breath.fromValue = @1; breath.toValue = @.94; breath.duration = .95; breath.autoreverses = YES; breath.repeatCount = HUGE_VALF;
        [throbber.layer addAnimation:breath forKey:@"airdeck.loading.breath"];
    }
    UIStackView *splash = stack(UILayoutConstraintAxisVertical, 22, @[throbber, stack(UILayoutConstraintAxisHorizontal, 10, @[turning, self.doing])]);
    splash.alignment = UIStackViewAlignmentCenter;
    self.splash = splash;
    [self.scroll addSubview:self.content];
    for (UIView *v in @[self.scroll, self.bottom, splash]) [self.view addSubview:v];
    for (UIView *v in @[self.scroll, self.content, self.bottom, splash]) v.translatesAutoresizingMaskIntoConstraints = NO;
    UILayoutGuide *safe = self.view.safeAreaLayoutGuide, *in = self.scroll.contentLayoutGuide;
    NSLayoutConstraint *wide = [self.bottom.widthAnchor constraintEqualToAnchor:safe.widthAnchor constant:-40];
    wide.priority = UILayoutPriorityRequired - 1;
    self.contentWidth = [self.content.widthAnchor constraintEqualToConstant:520];
    self.contentWidth.active = YES;
    [NSLayoutConstraint activateConstraints:@[
        [self.scroll.topAnchor constraintEqualToAnchor:safe.topAnchor], [self.scroll.bottomAnchor constraintEqualToAnchor:self.bottom.topAnchor constant:-10],
        [self.scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor], [self.scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.content.topAnchor constraintEqualToAnchor:in.topAnchor constant:16], [self.content.bottomAnchor constraintEqualToAnchor:in.bottomAnchor constant:-16],
        [in.widthAnchor constraintEqualToAnchor:self.scroll.widthAnchor],
        [self.content.centerXAnchor constraintEqualToAnchor:in.centerXAnchor],
        [self.content.widthAnchor constraintLessThanOrEqualToAnchor:self.scroll.widthAnchor],
        [self.bottom.centerXAnchor constraintEqualToAnchor:safe.centerXAnchor], [self.bottom.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-8],
        [self.bottom.widthAnchor constraintLessThanOrEqualToConstant:520], wide,
        [splash.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor], [splash.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor]]];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(again) name:UIApplicationDidBecomeActiveNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(again) name:@"AirDeckLocalVPNReturned" object:nil];
    [self wait];
    [self refresh];
    if (valve_here() && !windows_here()) [self download];  // a new version of the app
}
// Nothing starts on its own: the dashboard waits for the user to press Play.
// The timer only watches the VPN state so the readiness row stays current.
- (void)wait {
    __block int turn = 0;
    self.watch = [NSTimer scheduledTimerWithTimeInterval:.25 repeats:YES block:^(NSTimer *t) {
        if (++turn % 8 == 0) [self look];
    }];
}
// Whether the VPN is on, as long as that matters here
- (void)look {
    if (self.looking || self.starting || self.vpn == 1 || ![self own] || !unlock_paired() || UIApplication.sharedApplication.applicationState != UIApplicationStateActive) return;
    self.looking = true;
    unlock_look(^(int outcome) {
        self.looking = false;
        self.vpn = outcome == UNLOCK_DONE;
        if (self.vpn == 1) {
            [SAVED setBool:YES forKey:@"setUp"];
            // VPN on: just mark ready. Unlocking/starting happens only when the
            // user presses Play (see the Play button), never automatically.
        }
        if (outcome == UNLOCK_NOT_PAIRED) { unlock_forget(); self.problem = NOT_PAIRED; }
        [self refresh];
    });
}
// Back from another app
- (void)again {
    if (self.vpn == 1) self.vpn = -1;
    [self look];
    [self refresh];
    if (self.starting && !self.asking && !self.started) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 10 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{  // from StikDebug
        if (!self.started && !self.asking && self.starting) [self stop:@"StikDebug did not unlock the app. Check that its VPN is on."];
    });
}

// Drawing

- (UIButton *)button:(NSString *)title does:(void (^)(void))does {
    UIButtonConfiguration *look = UIButtonConfiguration.filledButtonConfiguration;
    look.attributedTitle = [[NSAttributedString alloc] initWithString:title attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold]}];
    look.baseBackgroundColor = BLUE; look.baseForegroundColor = UIColor.whiteColor; look.background.cornerRadius = 16; look.cornerStyle = UIButtonConfigurationCornerStyleFixed;
    UIButton *b = [UIButton buttonWithConfiguration:look primaryAction:nil];
    [b addAction:[UIAction actionWithHandler:^(UIAction *a) { does(); }] forControlEvents:UIControlEventTouchUpInside];
    [b.heightAnchor constraintEqualToConstant:54].active = YES;
    return b;
}
- (UIButton *)link:(NSString *)title does:(void (^)(void))does {
    UIButtonConfiguration *look = UIButtonConfiguration.plainButtonConfiguration;
    look.attributedTitle = [[NSAttributedString alloc] initWithString:title attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:15]}];
    look.baseForegroundColor = BLUE;
    UIButton *b = [UIButton buttonWithConfiguration:look primaryAction:nil];
    [b addAction:[UIAction actionWithHandler:^(UIAction *a) { does(); }] forControlEvents:UIControlEventTouchUpInside];
    [b.heightAnchor constraintEqualToConstant:40].active = YES;
    return b;
}
- (void)add:(UIView *)v space:(CGFloat)space {
    UIStackView *target = self.drawing ?: self.content;
    [target addArrangedSubview:v];
    [target setCustomSpacing:space afterView:v];
}
// The head of a page: how far the player is, a picture, what is to be done and why
- (void)head:(int)number picture:(NSString *)picture title:(NSString *)title why:(NSString *)why {
    UIStackView *parts = stack(UILayoutConstraintAxisHorizontal, 6, @[]);
    int count = [self own] ? 3 : 2;
    for (int i = 0; i < count; i++) {
        UIView *part = [UIView new];
        part.backgroundColor = i <= number ? BLUE : [UIColor colorWithWhite:1 alpha:.12]; part.layer.cornerRadius = 2;
        [parts addArrangedSubview:sized(part, 34, 4)];
    }
    UIView *round = sized([UIView new], 92, 92), *image = symbol(picture, 38, BLUE);
    round.backgroundColor = [BLUE colorWithAlphaComponent:.14]; round.layer.cornerRadius = 46;
    image.translatesAutoresizingMaskIntoConstraints = NO;
    [round addSubview:image];
    [NSLayoutConstraint activateConstraints:@[[image.centerXAnchor constraintEqualToAnchor:round.centerXAnchor], [image.centerYAnchor constraintEqualToAnchor:round.centerYAnchor]]];
    UILabel *name = text(title, 28, UIFontWeightBold, UIColor.whiteColor), *reason = text(why, 16, UIFontWeightRegular, SOFT);
    name.textAlignment = reason.textAlignment = NSTextAlignmentCenter;
    for (NSArray *a in @[@[parts, @36], @[round, @22]]) {
        UIStackView *middle = stack(UILayoutConstraintAxisVertical, 0, @[a[0]]);
        middle.alignment = UIStackViewAlignmentCenter;
        [self add:middle space:[a[1] doubleValue]];
    }
    [self add:name space:10];
    [self add:reason space:28];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if (!self.contentWidth) return;
    CGFloat available = MAX(0, self.view.safeAreaLayoutGuide.layoutFrame.size.width - 48);
    BOOL dashboard = [self page] == HOME;
    self.contentWidth.constant = dashboard ? self.scroll.bounds.size.width : MIN(available, 520);
}
- (void)viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    [super viewWillTransitionToSize:size withTransitionCoordinator:coordinator];
    [coordinator animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> context) {
        self.drawn = nil;
        [self refresh];
    }];
}
- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    [super traitCollectionDidChange:previous];
    if (previous.horizontalSizeClass != self.traitCollection.horizontalSizeClass) {
        self.drawn = nil;
        [self refresh];
    }
}
- (void)refresh {
    if (!self.isViewLoaded || self.started) return;
    self.splash.hidden = !self.starting;
    self.scroll.hidden = self.bottom.hidden = self.starting;
    Page page = [self page];
    [self setNeedsUpdateOfSupportedInterfaceOrientations];
    bool vpnApp = can_open(@"clashmi://"), profile = [SAVED boolForKey:@"vpnProfile"];
    // Drawn anew only when something is different, so that an open menu stays
    NSString *now = [NSString stringWithFormat:@"%d %d %d %d %d %d %d %d %d %d %@ %@ %@ %@ %@ %@ %@ %@ %@ %@", page, self.busy, vpnApp, profile, self.vpn, [self own], [self stikdebug], unlock_paired(), self.broken, self.copying, self.problem, self.copied, self.selectedTab, own_games(), self.searchText ?: @"", [SAVED arrayForKey:@"navTabOrder"], [SAVED arrayForKey:@"navTabShelved"], [SAVED arrayForKey:@"navTabHidden"], [SAVED stringForKey:@"launcherTabLayout"] ?: @"auto"];
    if ([now isEqual:self.drawn]) return;
    self.drawn = now;
    for (UIStackView *s in @[self.content, self.bottom]) for (UIView *v in s.arrangedSubviews) [v removeFromSuperview];
    if (page == STEAM) [self drawSteam];
    else if (page == PAIR) [self drawPair];
    else if (page == VPN) [self drawVPN:vpnApp profile:profile];
    else if (page == STIKDEBUG) [self drawStikDebug];
    else [self drawHome];
    if (self.problem) {
        UIView *said = card(@[row(symbol(@"exclamationmark.triangle.fill", 18, AMBER), self.problem, nil, nil)]);
        if (page == HOME) [self.content insertArrangedSubview:said atIndex:1];
        else [self.content addArrangedSubview:said];
    }
}
- (void)drawSteam {
    bool update = valve_here();
    [self head:0 picture:@"arrow.down.to.line" title:update ? @"One moment" : @"Get Steam"
           why:update ? @"This version of AirDeck brings a new part for Windows games." : @"Your Steam library, on your iPhone. Everything runs here: nothing is streamed."];
    if (self.busy) {
        self.bar = [UIProgressView new]; self.bar.progressTintColor = BLUE; self.bar.trackTintColor = [UIColor colorWithWhite:1 alpha:.12];
        self.amount = text(@"Starting the download", 14, UIFontWeightRegular, SOFT);
        self.amount.textAlignment = NSTextAlignmentCenter;
        [self add:self.bar space:12];
        [self add:self.amount space:12];
        return;
    }
    [self add:card(@[row(symbol(@"checkmark.seal", 20, BLUE), @"Valve's own client", @"Downloaded from Valve, 330 MB, and never changed", nil),
                     row(symbol(@"gamecontroller", 20, BLUE), @"Your Windows games", @"With the Proton that Steam downloads", nil)]) space:12];
    [self.bottom addArrangedSubview:[self button:update ? @"Try again" : @"Download Steam" does:^{ [self download]; }]];
}
- (void)drawPair {
    [self head:1 picture:@"link" title:@"Pair with this iPhone" why:@"iOS lets Steam run only if AirDeck may unlock itself. You do this once."];
    [self add:card(@[step(1, @"Open Settings with the button below", @"Allow the local network if iOS asks", false),
                     step(2, @"Go to Privacy & Security, then Developer Mode", nil, false),
                     step(3, @"Tap Pair with AirDeck", @"Then come back here", false)]) space:12];
    [self.bottom addArrangedSubview:[self button:@"Open Settings" does:^{ [self pair]; }]];
    [self.bottom addArrangedSubview:[self link:@"Use StikDebug instead" does:^{ [self useOwn:false]; }]];
}
- (void)drawVPN:(bool)app profile:(bool)profile {
    [self head:2 picture:@"arrow.trianglehead.2.clockwise.rotate.90" title:@"Turn on the VPN" why:@"iOS takes the unlock only from outside the iPhone. LocalDevVPN Loopback or Clash Mi can return here; AirDeck uses your saved pairing when its loopback is reachable."];
    [self add:card(@[step(1, @"Install Clash Mi", @"Free, from the App Store", app),
                     step(2, @"Add the AirDeck profile", @"In Clash Mi, tap ✓ at the top right to save it", app && profile),
                     step(3, @"Select AirDeck.yaml and connect", @"Allow the VPN, then come back here", false)]) space:12];
    [self.bottom addArrangedSubview:[self button:!app ? @"Get Clash Mi" : !profile ? @"Add the profile" : @"Open Clash Mi" does:^{
        if (!app) open_page(VPN_PAGE);
        else if (!profile) [self addProfile];
        else open_page(@"clashmi://connect");
    }]];
    [self.bottom addArrangedSubview:app && profile ? [self link:@"Add the profile again" does:^{ [self addProfile]; }]
                                                   : [self link:@"Use StikDebug instead" does:^{ [self useOwn:false]; }]];
    [self.bottom addArrangedSubview:[self link:@"Connect LocalDevVPN Loopback" does:^{ [self connectLocalDevVPN]; }]];
}
- (void)drawStikDebug {
    [self head:1 picture:@"lock.open" title:@"Install StikDebug" why:@"iOS lets Steam run only if something unlocks AirDeck. StikDebug, a free app, does it at every start."];
    [self add:card(@[step(1, @"Install StikDebug", @"Its page explains how", false), step(2, @"Set it up, with its VPN", nil, false), step(3, @"Come back here", nil, false)]) space:12];
    [self.bottom addArrangedSubview:[self button:@"Get StikDebug" does:^{ open_page(STIKDEBUG_PAGE); }]];
    if (unlock_possible()) [self.bottom addArrangedSubview:[self link:@"Set up without StikDebug" does:^{ [self useOwn:true]; }]];
}
- (UIView *)title:(NSString *)title {
    UIStackView *s = stack(UILayoutConstraintAxisVertical, 0, @[text(title, 14, UIFontWeightSemibold, SOFT)]);
    s.layoutMarginsRelativeArrangement = YES; s.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(12, 16, 0, 16);
    return s;
}
- (UIView *)homeSection:(NSString *)title rows:(NSArray<UIView *> *)rows {
    return stack(UILayoutConstraintAxisVertical, 8, @[[self title:title], card(rows)]);
}
- (void)chooseTab:(NSString *)tab {
    if ([self.selectedTab isEqualToString:tab]) return;
    void (^change)(void) = ^{
        self.selectedTab = tab;
        self.drawn = nil;
        [self refresh];
    };
    // DroidDeck FrontEndContent.Pane: a swipe-driven tab change slides horizontally
    // (fadeIn 260ms delay 40 + slideIn 360ms, togetherWith fadeOut 160ms + slideOut 220ms),
    // offset by width/8 in the swipe direction. A plain tap crossfades (fadeIn 300ms
    // delay 80 + rise 420ms delay 80 by height/24, out fadeOut 170ms + rise height/40).
    // UIKit equivalent: animate the scroll content's alpha + transform around the swap.
    if (UIAccessibilityIsReduceMotionEnabled()) { change(); return; }
    UIView *pane = self.scroll;
    CGFloat w = MAX(1, pane.bounds.size.width), h = MAX(1, pane.bounds.size.height);
    NSInteger dir = self.pageSwipeDir;
    if (dir != 0) {
        CGAffineTransform inFrom = CGAffineTransformMakeTranslation(w * dir / 8.0, 0);
        CGAffineTransform outTo = CGAffineTransformMakeTranslation(-w * dir / 8.0, 0);
        pane.transform = inFrom; pane.alpha = 0;
        [UIView animateWithDuration:.36 delay:.04 options:UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionBeginFromCurrentState animations:^{
            pane.transform = CGAffineTransformIdentity; pane.alpha = 1;
        } completion:nil];
        // The outgoing content is already replaced by refresh inside the swap below;
        // fade it quickly first so the slide reads as two pages crossing.
        [UIView animateWithDuration:.16 animations:^{ pane.alpha = .35; } completion:^(BOOL f) {
            change();
            pane.transform = inFrom; pane.alpha = 0;
            [UIView animateWithDuration:.36 delay:.04 options:UIViewAnimationOptionAllowUserInteraction animations:^{
                pane.transform = CGAffineTransformIdentity; pane.alpha = 1;
            } completion:nil];
        }];
        (void)outTo;
    } else {
        [UIView animateWithDuration:.17 animations:^{ pane.alpha = 0; pane.transform = CGAffineTransformMakeTranslation(0, -h / 40.0); } completion:^(BOOL f) {
            change();
            pane.transform = CGAffineTransformMakeTranslation(0, h / 24.0); pane.alpha = 0;
            [UIView animateWithDuration:.42 delay:.08 options:UIViewAnimationOptionAllowUserInteraction animations:^{
                pane.transform = CGAffineTransformIdentity; pane.alpha = 1;
            } completion:nil];
        }];
    }
}
- (UIButton *)tabPlaceMenu:(NSString *)key {  // TabsSettings: Bar / More / Hidden per tab
    NSMutableArray *acts = [NSMutableArray new];
    for (NSString *place in @[@"bar", @"more", @"hidden"]) {
        if ([place isEqualToString:@"hidden"] && [key isEqualToString:@"setup"]) continue;  // setup is never hideable
        NSString *p = [place copy];
        UIAction *a = [UIAction actionWithTitle:[p capitalizedString] image:nil identifier:nil handler:^(UIAction *x) {
            NSMutableSet *shelved = [airdeck_tab_shelved() mutableCopy], *hidden = [airdeck_tab_hidden() mutableCopy];
            [shelved removeObject:key]; [hidden removeObject:key];
            if ([p isEqualToString:@"more"]) [shelved addObject:key];
            if ([p isEqualToString:@"hidden"]) [hidden addObject:key];
            airdeck_save_tabs(airdeck_tab_order(), shelved, hidden);
            self.drawn = nil; [self refresh];
        }];
        a.state = [airdeck_tab_place(key) isEqualToString:p] ? UIMenuElementStateOn : UIMenuElementStateOff;
        [acts addObject:a];
    }
    return menu(acts);
}
- (void)searchChanged:(UITextField *)f { self.searchText = f.text; }
- (BOOL)textFieldShouldReturn:(UITextField *)f { [f resignFirstResponder]; self.searchText = f.text; self.drawn = nil; [self refresh]; return YES; }
// DroidDeck PageSwipe.kt: a horizontal swipe past 72pt, or a 32pt fling over 900pt/s, turns the page.
- (void)pageSwiped:(UIPanGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateEnded) return;
    CGPoint t = [g translationInView:g.view], v = [g velocityInView:g.view];
    BOOL far = fabs(t.x) > 72;
    BOOL flung = fabs(t.x) > 32 && fabs(v.x) > 900 && ((v.x > 0) == (t.x > 0));
    if (!(fabs(t.x) > fabs(t.y) * 1.5 && (far || flung))) return;
    NSArray *keys = airdeck_listed_tabs();
    NSInteger at = [keys indexOfObject:self.selectedTab ?: @"steam"];
    if (at == NSNotFound) return;
    NSInteger next = at + (t.x < 0 ? 1 : -1);
    if (next < 0 || next >= (NSInteger)keys.count) return;
    self.pageSwipeDir = t.x < 0 ? 1 : -1;  // left swipe -> next page slides in from the right
    [self chooseTab:keys[next]];
    self.pageSwipeDir = 0;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldReceiveTouch:(UITouch *)t { return ![t.view isKindOfClass:UIControl.class]; }
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)o { return YES; }
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g {
    if ([g isKindOfClass:UIPanGestureRecognizer.class]) {
        CGPoint t = [(UIPanGestureRecognizer *)g translationInView:g.view];
        return fabs(t.x) > fabs(t.y) * 2;
    }
    return YES;
}
- (UIView *)tabNavigation:(BOOL)landscapeRail {
    BOOL sideBySide = landscapeRail;
    BOOL horizontal = !landscapeRail;
    NSArray<NSString *> *bar = airdeck_bar_tabs(), *more = airdeck_more_tabs();
    // DroidDeck LauncherTabLayout.usesDropdown + TabMenu.tabsAsMenu, verbatim:
    //   AUTO      -> automatic  = portrait || (width < 600 && width/count < 96)
    //   PORTRAIT  -> portrait
    //   LANDSCAPE -> landscape
    //   DROPDOWN  -> always
    //   TABS      -> never
    // tabsAsMenu(width, count) = count > 2 && width < 600 && width/count < 96.
    NSString *layout = [SAVED stringForKey:@"launcherTabLayout"] ?: @"auto";
    CGFloat width = MAX(1, self.view.bounds.size.width);
    NSInteger count = bar.count;
    BOOL asMenu = count > 2 && width < 600 && width / MAX(count, 1) < 96;
    BOOL automatic = horizontal || asMenu;
    BOOL dropdown = count > 1 && ([layout isEqualToString:@"dropdown"] || ([layout isEqualToString:@"auto"] && automatic) ||
        ([layout isEqualToString:@"portrait"] && horizontal) ||
        ([layout isEqualToString:@"landscape"] && landscapeRail));
    if (dropdown) {  // TabMenu chip naming the shown tab, opening the list
        NSString *key = [self.selectedTab isEqualToString:@"more"] ? @"steam" : (self.selectedTab ?: @"steam");
        if (![airdeck_listed_tabs() containsObject:key]) key = bar.firstObject ?: @"steam";
        UIButtonConfiguration *look = UIButtonConfiguration.tintedButtonConfiguration;
        look.title = airdeck_tab_title(key);
        look.image = [UIImage systemImageNamed:airdeck_tab_symbol(key)];
        look.imagePlacement = NSDirectionalRectEdgeLeading; look.imagePadding = 8;
        look.cornerStyle = UIButtonConfigurationCornerStyleFixed;
        look.contentInsets = NSDirectionalEdgeInsetsMake(10, 14, 10, 10);
        look.baseBackgroundColor = rgb(0x152A43); look.baseForegroundColor = BLUE;
        UIButton *chip = [UIButton buttonWithConfiguration:look primaryAction:nil];
        pressMotion(chip);
        NSMutableArray *acts = [NSMutableArray new];
        for (NSString *k in airdeck_listed_tabs()) {
            NSString *chosen = [k copy];
            UIAction *a = [UIAction actionWithTitle:airdeck_tab_title(k) image:[UIImage systemImageNamed:airdeck_tab_symbol(k)] identifier:nil handler:^(UIAction *x) { [self chooseTab:chosen]; }];
            a.state = [self.selectedTab isEqualToString:k] ? UIMenuElementStateOn : UIMenuElementStateOff;
            [acts addObject:a];
        }
        chip.menu = [UIMenu menuWithTitle:@"Tabs" children:acts];
        chip.showsMenuAsPrimaryAction = YES; chip.changesSelectionAsPrimaryAction = YES;
        [chip.heightAnchor constraintEqualToConstant:48].active = YES;
        return chip;
    }
    UIScrollView *scroll = [UIScrollView new];
    scroll.showsHorizontalScrollIndicator = NO;
    scroll.showsVerticalScrollIndicator = NO;
    scroll.alwaysBounceVertical = !horizontal;
    scroll.alwaysBounceHorizontal = horizontal;
    UIStackView *items = stack(horizontal ? UILayoutConstraintAxisHorizontal : UILayoutConstraintAxisVertical, sideBySide ? 4 : 6, @[]);
    items.alignment = UIStackViewAlignmentFill;
    items.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:items];
    NSMutableArray<NSLayoutConstraint *> *layoutConstraints = [NSMutableArray arrayWithArray:@[
        [items.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor],
        [items.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor],
        [items.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor],
        [items.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor],
    ]];
    [layoutConstraints addObject:horizontal ? [items.heightAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.heightAnchor]
                              : [items.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor]];
    [NSLayoutConstraint activateConstraints:layoutConstraints];
    CGFloat itemHeight = horizontal ? 56 : MAX(52, MIN(68, self.view.bounds.size.height * .085));
    NSArray<NSString *> *shown = more.count ? [bar arrayByAddingObject:@"more"] : bar;
    for (NSString *key in shown) {
        BOOL isMore = [key isEqualToString:@"more"];
        BOOL active = isMore ? [more containsObject:self.selectedTab] : [self.selectedTab isEqualToString:key];
        UIButtonConfiguration *look = UIButtonConfiguration.tintedButtonConfiguration;
        look.title = airdeck_tab_title(key);
        look.image = [UIImage systemImageNamed:airdeck_tab_symbol(key)];
        look.imagePlacement = sideBySide ? NSDirectionalRectEdgeLeading : NSDirectionalRectEdgeTop;
        look.imagePadding = sideBySide ? 10 : 5;
        look.cornerStyle = UIButtonConfigurationCornerStyleFixed;
        look.contentInsets = sideBySide ? NSDirectionalEdgeInsetsMake(8, 10, 8, 6) : NSDirectionalEdgeInsetsMake(7, 2, 7, 2);
        look.baseBackgroundColor = active ? rgb(0x152A43) : UIColor.clearColor;
        look.baseForegroundColor = active ? BLUE : SOFT;
        UIButton *button = [UIButton buttonWithConfiguration:look primaryAction:nil];
        button.contentHorizontalAlignment = sideBySide ? UIControlContentHorizontalAlignmentLeading : UIControlContentHorizontalAlignmentCenter;
        pressMotion(button);
        if (horizontal) [button.widthAnchor constraintGreaterThanOrEqualToConstant:72].active = YES;
        if (isMore) {  // NavTabs.MORE: opens the shelved tabs
            NSMutableArray *acts = [NSMutableArray new];
            for (NSString *k in more) {
                NSString *chosen = [k copy];
                UIAction *a = [UIAction actionWithTitle:airdeck_tab_title(k) image:[UIImage systemImageNamed:airdeck_tab_symbol(k)] identifier:nil handler:^(UIAction *x) { [self chooseTab:chosen]; }];
                a.state = [self.selectedTab isEqualToString:k] ? UIMenuElementStateOn : UIMenuElementStateOff;
                [acts addObject:a];
            }
            button.menu = [UIMenu menuWithTitle:@"More" children:acts];
            button.showsMenuAsPrimaryAction = YES; button.changesSelectionAsPrimaryAction = YES;
        } else {
            NSString *chosen = [key copy];
            [button addAction:[UIAction actionWithHandler:^(UIAction *action) { [self chooseTab:chosen]; }]
             forControlEvents:UIControlEventTouchUpInside];
        }
        [button.heightAnchor constraintGreaterThanOrEqualToConstant:itemHeight].active = YES;
        [items addArrangedSubview:button];
    }
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    return scroll;
}
- (void)drawSelectedTab {
    NSString *tab = self.selectedTab ?: @"steam";
    if ([tab isEqualToString:@"desktop"]) {
        [self add:[self homeSection:@"Desktop" rows:@[
            row(symbol(@"desktopcomputer", 20, BLUE), @"Standalone desktop mode is not available", @"The iOS build does not expose a separate Linux desktop. Steam and games remain available through Valve's client.", nil)
        ]] space:12];
        return;
    }
    if ([tab isEqualToString:@"games"]) {
        NSMutableArray<UIView *> *rows = [NSMutableArray new];
        [rows addObject:row(symbol(@"books.vertical.fill", 20, BLUE), @"Steam library", @"Browse your collection in Steam. Games run locally through the iOS-compatible runtime.", nil)];
        for (NSString *name in own_games()) {
            UIButton *remove = [self link:@"Remove" does:^{}];
            UIButtonConfiguration *look = remove.configuration; look.contentInsets = NSDirectionalEdgeInsetsZero; remove.configuration = look;
            UIAction *sure = [UIAction actionWithTitle:@"Delete the game and its files" image:nil identifier:nil handler:^(UIAction *action) { own_game_remove(name); self.drawn = nil; [self refresh]; }];
            sure.attributes = UIMenuElementAttributesDestructive;
            remove.menu = [UIMenu menuWithChildren:@[sure]]; remove.showsMenuAsPrimaryAction = YES;
            [rows addObject:row(nil, name, @"Imported Windows game", remove)];
        }
        UIButton *add = [self link:self.copying ? @"Adding…" : @"Choose" does:^{ own_game_add(self, ^(NSString *what, bool busy) { self.copied = what; self.copying = busy; self.drawn = nil; [self refresh]; }); }];
        UIButtonConfiguration *style = add.configuration; style.contentInsets = NSDirectionalEdgeInsetsZero; add.configuration = style;
        add.enabled = !self.copying;
        [rows addObject:row(nil, @"Add a non-Steam game", self.copied ?: @"Choose its folder in Files", add)];
        [self add:[self homeSection:@"Games" rows:rows] space:12];
        NSMutableArray *installed = [NSMutableArray new];
        for (NSDictionary *g in airdeck_steam_games()) if ([(NSNumber *)g[@"installed"] boolValue]) [installed addObject:g];
        [self add:airdeck_steam_grid(installed, self.searchText) space:12];
        return;
    }
    if ([tab isEqualToString:@"steam"]) {
        UITextField *field = [UITextField new];
        field.placeholder = @"Search library"; field.text = self.searchText; field.delegate = self;
        field.returnKeyType = UIReturnKeySearch; field.textColor = UIColor.whiteColor;
        field.font = [UIFont systemFontOfSize:16]; field.tintColor = BLUE;
        [field addTarget:self action:@selector(searchChanged:) forControlEvents:UIControlEventEditingChanged];
        UIView *wrap = [UIView new]; field.translatesAutoresizingMaskIntoConstraints = NO;
        [wrap addSubview:field];
        [NSLayoutConstraint activateConstraints:@[
            [field.leadingAnchor constraintEqualToAnchor:wrap.leadingAnchor constant:16], [field.trailingAnchor constraintEqualToAnchor:wrap.trailingAnchor constant:-16],
            [field.topAnchor constraintEqualToAnchor:wrap.topAnchor constant:10], [field.bottomAnchor constraintEqualToAnchor:wrap.bottomAnchor constant:-10],
        ]];
        [self add:card(@[wrap]) space:12];
        NSMutableArray *installed = [NSMutableArray new];
        for (NSDictionary *g in airdeck_steam_games()) if ([(NSNumber *)g[@"installed"] boolValue]) [installed addObject:g];
        [self add:airdeck_steam_grid(installed, self.searchText) space:12];
        [self add:card(@[row(symbol(@"gamecontroller", 20, BLUE), @"Open Steam", @"Your Steam experience remains powered by Valve's client.", nil)]) space:12];
        return;
    }
    if ([tab isEqualToString:@"setup"] || [tab isEqualToString:@"input"]) {
        NSMutableArray<UIView *> *rows = [NSMutableArray arrayWithArray:@[
            // (Auto-start toggle removed: Steam only starts when Play is pressed.)
            row(nil, @"Unlock method", @"AirDeck or StikDebug", menu(@[[UIAction actionWithTitle:@"AirDeck" image:nil identifier:nil handler:^(UIAction *a) { [self useOwn:true]; }], [UIAction actionWithTitle:@"StikDebug" image:nil identifier:nil handler:^(UIAction *a) { [self useOwn:false]; }]])),
            row(nil, @"Control size", nil, pick(@"controlsSize", @[@"Small", @"Medium", @"Large"], @[@.85, @1, @1.15])),
            row(nil, @"Control visibility", nil, pick(@"controlsAlpha", @[@"Faint", @"Medium", @"Strong"], @[@.35, @.6, @.9])),
            row(nil, @"Show gamepad overlay in Steam", @"Keep the app's touch controls available in Steam.", toggle(@"controlsInSteam")),
            row(nil, @"Controller stick dead zone", @"Reduce drift near the center", pick(@"controlsDeadZone", @[@"Off", @"5%", @"10%", @"15%"], @[@0, @.05, @.10, @.15])),
            row(nil, @"Controller gyro aiming", @"Use exposed motion sensors as the right stick while it is centered", toggle(@"controllerGyroAim")),
            row(nil, @"Right trackpad instead of stick", nil, toggle(@"controlsTrackpad")),
            row(nil, @"Back buttons", nil, toggle(@"controlsBack")),
            row(nil, @"Vibrate when touched", nil, toggle(@"controlsTap")),
            row(nil, @"Controller rumble", nil, toggle(@"controlsRumble")),
        ]];
        if ([self own]) [rows insertObject:row(nil, @"Auto-JIT with loopback", @"Use the saved pairing as soon as AirDeck's loopback responds.", toggle(@"autoJITOnLoopback")) atIndex:1];
        if ([tab isEqualToString:@"setup"]) {
            NSMutableArray<UIMenuElement *> *colors = [NSMutableArray new];
            NSArray<NSString *> *names = @[@"Steam blue", @"Violet", @"Green", @"Amber"];
            for (NSInteger i = 0; i < names.count; i++) {
                UIAction *choice = [UIAction actionWithTitle:names[i] image:nil identifier:nil handler:^(UIAction *a) {
                    [SAVED setInteger:i forKey:@"launcherAccent"];
                    self.drawn = nil;
                    [self refresh];
                }];
                choice.state = [SAVED integerForKey:@"launcherAccent"] == i ? UIMenuElementStateOn : UIMenuElementStateOff;
                [colors addObject:choice];
            }
            [rows addObject:row(nil, @"Launcher accent", @"Choose the interface highlight color", menu(colors))];
            UIButton *pairButton = [self link:unlock_paired() ? @"Review" : @"Pair" does:^{ [self pair]; }];
            [rows addObject:row(symbol(@"iphone.gen3.radiowaves.left.and.right", 20, BLUE), @"Developer Mode pairing", @"Pair this iPhone once from iOS Settings using Developer Mode.", pairButton)];
            UIButton *share = [self link:@"Share" does:^{ [self shareLog]; }];
            UIButton *reset = [self link:@"Reset" does:^{}];
            for (UIButton *b in @[share, reset]) { UIButtonConfiguration *look = b.configuration; look.contentInsets = NSDirectionalEdgeInsetsZero; b.configuration = look; }
            UIAction *unlocking = [UIAction actionWithTitle:@"Unlocking" image:nil identifier:nil handler:^(UIAction *a) { [self reset:false]; }];
            UIAction *everything = [UIAction actionWithTitle:@"Unlocking, and download Steam again" image:nil identifier:nil handler:^(UIAction *a) { [self reset:true]; }];
            unlocking.attributes = everything.attributes = UIMenuElementAttributesDestructive;
            reset.menu = [UIMenu menuWithTitle:@"Your login, games and saves stay." children:@[unlocking, everything]];
            reset.showsMenuAsPrimaryAction = YES;
            NSMutableArray *layoutActs = [NSMutableArray new];
            for (NSArray<NSString *> *choice in @[@[@"auto", @"Automatic"], @[@"portrait", @"Portrait"], @[@"landscape", @"Landscape"], @[@"dropdown", @"Dropdown"], @[@"tabs", @"Tabs row"]]) {
                NSString *cid = [choice[0] copy];
                UIAction *a = [UIAction actionWithTitle:choice[1] image:nil identifier:nil handler:^(UIAction *x) { [SAVED setObject:cid forKey:@"launcherTabLayout"]; self.drawn = nil; [self refresh]; }];
                a.state = [[SAVED stringForKey:@"launcherTabLayout"] ?: @"auto" isEqualToString:cid] ? UIMenuElementStateOn : UIMenuElementStateOff;
                [layoutActs addObject:a];
            }
            [rows addObject:row(nil, @"Tab layout", @"How the tabs are shown", menu(layoutActs))];
            [rows addObject:row(nil, @"Help and diagnostics", @"Share the latest startup log or reset setup", share)];
            [rows addObject:row(nil, @"Set up again", nil, reset)];
        }
        [self add:[self homeSection:[tab isEqualToString:@"input"] ? @"Input settings" : @"Setup" rows:rows] space:12];
        if ([tab isEqualToString:@"setup"]) {
            NSMutableArray *tabRows = [NSMutableArray new];
            for (NSString *key in airdeck_tab_order())
                [tabRows addObject:row(symbol(airdeck_tab_symbol(key), 18, BLUE), airdeck_tab_title(key), [airdeck_tab_place(key) capitalizedString], [self tabPlaceMenu:key])];
            [self add:[self homeSection:@"Tabs" rows:tabRows] space:12];
        }
        return;
    }
    if ([tab isEqualToString:@"files"]) {
        NSString *dir = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES)[0] stringByAppendingPathComponent:@"Games"];
        NSMutableArray *rows = [NSMutableArray new];
        NSArray *names = [[NSFileManager.defaultManager contentsOfDirectoryAtPath:dir error:nil] sortedArrayUsingSelector:@selector(compare:)];
        for (NSString *name in names ?: @[]) {
            NSString *path = [dir stringByAppendingPathComponent:name];
            BOOL isDir = NO; [NSFileManager.defaultManager fileExistsAtPath:path isDirectory:&isDir];
            [rows addObject:row(symbol(isDir ? @"folder.fill" : @"doc.fill", 20, BLUE), name, airdeck_bytes(airdeck_folder_size(path)), nil)];
        }
        if (!rows.count) [rows addObject:row(symbol(@"folder", 20, SOFT), @"No imported games", @"Games copied into AirDeck appear here.", nil)];
        UIButton *add = [self link:self.copying ? @"Adding…" : @"Choose" does:^{ own_game_add(self, ^(NSString *what, bool busy) { self.copied = what; self.copying = busy; self.drawn = nil; [self refresh]; }); }];
        UIButtonConfiguration *style = add.configuration; style.contentInsets = NSDirectionalEdgeInsetsZero; add.configuration = style;
        add.enabled = !self.copying;
        [rows addObject:row(nil, @"Import a game folder", self.copied ?: @"Choose its folder in Files", add)];
        [self add:[self homeSection:@"Files" rows:rows] space:12];
        return;
    }
    if ([tab isEqualToString:@"downloads"] || [tab isEqualToString:@"updates"] || [tab isEqualToString:@"components"] || [tab isEqualToString:@"storage"]) {
        NSString *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES)[0];
        NSString *support = NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES)[0];
        NSString *title = [tab isEqualToString:@"downloads"] ? @"Downloads" : [tab isEqualToString:@"updates"] ? @"Updates" : [tab isEqualToString:@"storage"] ? @"Storage" : @"Compatibility components";
        NSMutableArray<UIView *> *rows = [NSMutableArray new];
        if ([tab isEqualToString:@"downloads"]) {  // appmanifest BytesDownloaded / BytesToDownload
            for (NSDictionary *g in airdeck_steam_games()) {
                if ([(NSNumber *)g[@"installed"] boolValue]) continue;
                long long done = [g[@"downloaded"] longLongValue], todo = [g[@"toDownload"] longLongValue];
                NSString *detail = todo > 0 ? [NSString stringWithFormat:@"%@ of %@ (%.0f%%)", airdeck_bytes(done), airdeck_bytes(done + todo), 100.0 * done / MAX(done + todo, 1)] : @"Waiting to download";
                [rows addObject:row(symbol(@"arrow.down.circle.fill", 20, BLUE), g[@"name"], detail, nil)];
            }
            if (!rows.count) [rows addObject:row(symbol(@"checkmark.circle.fill", 20, GOOD), @"No active downloads", @"Everything in your library is installed.", nil)];
        } else if ([tab isEqualToString:@"updates"]) {  // Documents/valve/<version>, newest first
            NSString *base = [docs stringByAppendingPathComponent:@"valve"];
            NSArray *versions = [[NSFileManager.defaultManager contentsOfDirectoryAtPath:base error:nil] sortedArrayUsingComparator:^NSComparisonResult(NSString *a, NSString *b) { return b.longLongValue > a.longLongValue ? NSOrderedAscending : NSOrderedDescending; }];
            if (!versions.count) [rows addObject:row(symbol(@"arrow.triangle.2.circlepath", 20, BLUE), @"Steam client", valve_here() ? @"Installed" : @"Not installed", nil)];
            for (NSString *v in versions ?: @[]) [rows addObject:row(symbol(@"shippingbox", 20, BLUE), [NSString stringWithFormat:@"Steam %@", v], [versions indexOfObject:v] ? airdeck_bytes(airdeck_folder_size([base stringByAppendingPathComponent:v])) : @"In use", nil)];
            [rows addObject:row(nil, @"Windows runtime", windows_here() ? @"Installed" : @"Not installed", nil)];
        } else if ([tab isEqualToString:@"storage"]) {  // folder sizes on this iPhone
            [rows addObject:row(symbol(@"internaldrive.fill", 20, BLUE), @"Steam library", airdeck_bytes(airdeck_folder_size(airdeck_steam_root())), nil)];
            [rows addObject:row(symbol(@"shippingbox", 20, BLUE), @"Valve client packages", airdeck_bytes(airdeck_folder_size([docs stringByAppendingPathComponent:@"valve"])), nil)];
            [rows addObject:row(symbol(@"gamecontroller", 20, BLUE), @"Windows runtime (Wine)", airdeck_bytes(airdeck_folder_size([docs stringByAppendingPathComponent:@"windows"])), nil)];
            [rows addObject:row(symbol(@"folder.fill", 20, BLUE), @"Imported games", airdeck_bytes(airdeck_folder_size([docs stringByAppendingPathComponent:@"Games"])), nil)];
            [rows addObject:row(symbol(@"photo.fill", 20, BLUE), @"Cover art cache", airdeck_bytes(airdeck_folder_size([airdeck_cover_cache(@"", @"") stringByDeletingLastPathComponent])), nil)];
            NSDictionary *vol = [[NSURL fileURLWithPath:support] resourceValuesForKeys:@[NSURLVolumeTotalCapacityKey, NSURLVolumeAvailableCapacityKey] error:nil];
            if (vol[NSURLVolumeTotalCapacityKey]) [rows addObject:row(symbol(@"iphone", 20, BLUE), @"Device storage", [NSString stringWithFormat:@"%@ free of %@", airdeck_bytes([vol[NSURLVolumeAvailableCapacityKey] longLongValue]), airdeck_bytes([vol[NSURLVolumeTotalCapacityKey] longLongValue])], nil)];
        } else {  // components
            [rows addObject:row(symbol(@"checkmark.seal", 20, BLUE), @"Valve Steam client", valve_here() ? @"Installed" : @"Not installed", nil)];
            [rows addObject:row(symbol(@"shippingbox", 20, BLUE), @"Proton / Windows runtime", windows_here() ? airdeck_bytes(airdeck_folder_size([docs stringByAppendingPathComponent:@"windows"])) : @"Not installed", nil)];
            [rows addObject:row(symbol(@"waveform.path.ecg", 20, BLUE), @"Performance HUD", @"Frame rate, frame times, CPU/GPU load, memory and battery. iOS does not expose device temperature or clock readings.", nil)];
        }
        [self add:[self homeSection:title rows:rows] space:12];
        return;
    }
    NSDictionary<NSString *, NSArray<NSString *> *> *info = @{
        @"steam": @[@"Steam", @"Valve's client provides Big Picture, Steam Input, cloud saves, achievements and Remote Play. AirDeck supplies the iOS runtime and Proton."],
        @"frozen": @[@"Frozen apps", @"Android process freezing relies on Android system services. iOS suspends apps under its own lifecycle rules, so this feature cannot be reproduced as an iOS app control."],
        @"stores": @[@"Stores", @"Steam is integrated through Valve's client. GOG, Epic, Xbox, Battle.net, Amazon, itch.io, Game Jolt, EA, Ubisoft and Rockstar libraries are not connected here; Windows games can be imported from Files."],
        @"recomps": @[@"Recommendations", @"Steam recommendations and discovery are available in the Steam client. Android device-specific recommendation sources are not available in this iOS build."],
        @"soundtracks": @[@"Soundtracks", @"Steam soundtrack management is provided by Valve's Steam client; the iOS app does not maintain a separate soundtrack library."],
        @"sync": @[@"Sync", @"Steam Cloud sync remains managed by Steam. Android file-sync and background transfer services are not used by the iOS runtime."],
        @"decky": @[@"Decky plugins", @"Decky is a Steam Deck/Linux plugin loader and cannot run inside this iOS app."],
        @"boot-movies": @[@"Boot movies", @"Steam Deck boot animations and Android boot-movie installation are not supported by iOS."],
        @"npu": @[@"NPU", @"The Android NPU driver and device-tuning controls are platform-specific. This iOS build retains its Metal-based graphics compatibility path."],
        @"companions": @[@"Companions", @"Android companion-device features are not part of this iOS build. Quest support is deferred until a future Vision Pro / visionOS target."],
        @"vr": @[@"VR & hand tracking", @"SteamVR needs a headset renderer and tracking bridge that AirDeck does not have. DroidDeck's camera hand tracking uses Android CameraX and MediaPipe; the Joy-Con is a Bluetooth IMU controller, not the hand-tracking camera. iOS does not expose the Joy-Con IR camera through GameController. Quest integration is deferred for a future Vision Pro / visionOS target. Controllers that expose GCMotion can use the optional gyro-aim setting."],
        @"nexus": @[@"Nexus Mods", @"Nexus Mods integration is not currently implemented in the iOS app. The existing Steam/Proton compatibility workflow is unchanged."],
        @"android-apps": @[@"Android apps", @"Android APK installation and Android home-screen integration cannot be used on iPhone or iPad."],
        @"agent": @[@"Agent", @"The Android agent/companion service depends on Android background and accessibility APIs and is not included in the iOS target."],
    };
    NSArray<NSString *> *copy = info[tab] ?: info[@"steam"];
    [self add:[self homeSection:copy[0] rows:@[row(symbol(@"info.circle", 20, BLUE), copy[0], copy[1], nil)]] space:12];
    if ([tab isEqualToString:@"stores"]) {
        UIButton *cloud = [self link:@"Open in Safari" does:^{ open_page(@"https://www.xbox.com/play"); }];
        [self add:card(@[row(symbol(@"cloud", 20, BLUE), @"Xbox Cloud Gaming", @"Opens the Xbox web player outside AirDeck.", cloud)]) space:12];
    }
    if ([tab isEqualToString:@"steam"] || [tab isEqualToString:@"stores"] || [tab isEqualToString:@"soundtracks"]) {
        [self add:card(@[row(symbol(@"gamecontroller", 20, BLUE), @"Open Steam", @"Your Steam experience remains powered by Valve's client.", nil)]) space:12];
    }
}
- (void)drawHome {
    bool own = [self own], off = own && self.vpn == 0;
    UIImageView *checking = (UIImageView *)symbol(@"circle.dotted", 20, SOFT);
    if (!UIAccessibilityIsReduceMotionEnabled()) {
        CABasicAnimation *turn = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
        turn.fromValue = @0; turn.toValue = @(M_PI * 2); turn.duration = 1.9; turn.repeatCount = HUGE_VALF;
        [checking.layer addAnimation:turn forKey:@"airdeck.waiting.turn"];
    }
    UIView *state = !own ? row(symbol(@"lock.open", 20, BLUE), @"StikDebug unlocks the app", @"Its VPN has to be on", nil)
        : off ? row(symbol(@"exclamationmark.circle.fill", 20, AMBER), @"The VPN is off", @"Turn it on in Clash Mi, with the AirDeck profile.", nil)
        : self.vpn == 1 ? row(symbol(@"checkmark.circle.fill", 20, GOOD), @"Ready to play", @"The iOS runtime and Steam library are ready.", nil)
        : row(checking, @"Checking readiness", @"AirDeck is checking the unlock connection.", nil);
    UIView *status = card(@[state]);
    status.backgroundColor = [UIColor colorWithWhite:0 alpha:.48];
    status.layer.cornerRadius = 14;
    status.clipsToBounds = YES;

    CGFloat screenWidth = MAX(1, self.view.bounds.size.width);
    CGFloat screenHeight = MAX(1, self.view.bounds.size.height);
    BOOL landscapeRail = screenWidth > screenHeight && screenWidth >= 700;
    // DroidDeck SideRail: width 92dp, or 64dp when icon-only (narrow screen or labels
    // hidden). Original isNarrowScreen is a width-class check; here the rail is already
    // landscape-only, so icon-only follows the same narrow-width threshold.
    BOOL railIconOnly = screenWidth < 700 || ![SAVED boolForKey:@"railLabelsShown"] && [SAVED objectForKey:@"railLabelsShown"] != nil;
    CGFloat sidebarWidth = landscapeRail ? (railIconOnly ? 64 : 92) : screenWidth;
    CGFloat markSize = landscapeRail ? MAX(32, MIN(48, sidebarWidth * .34)) : 38;
    CGFloat resumeHeight = landscapeRail ? MAX(78, MIN(108, screenHeight * .13)) : 48;

    UIView *launcher = [UIView new];
    launcher.backgroundColor = BACK;
    launcher.translatesAutoresizingMaskIntoConstraints = NO;
    [self add:launcher space:0];
    [launcher.widthAnchor constraintEqualToAnchor:self.content.widthAnchor].active = YES;
    // Fixed to the actual view height. Anchoring to scroll.frameLayoutGuide made the
    // height depend on the scroll view's own (initially zero) frame, collapsing the
    // whole dashboard into a thin strip at the top of the screen.
    CGFloat launcherHeight = MAX(320, screenHeight - 32);
    [launcher.heightAnchor constraintEqualToConstant:launcherHeight].active = YES;

    UIView *sidebar = [UIView new];
    sidebar.backgroundColor = rgb(0x0C0E11);
    [launcher addSubview:sidebar];
    sidebar.translatesAutoresizingMaskIntoConstraints = NO;
    if (landscapeRail) {
        [NSLayoutConstraint activateConstraints:@[
            [sidebar.leadingAnchor constraintEqualToAnchor:launcher.leadingAnchor],
            [sidebar.topAnchor constraintEqualToAnchor:launcher.topAnchor],
            [sidebar.bottomAnchor constraintEqualToAnchor:launcher.bottomAnchor],
            [sidebar.widthAnchor constraintEqualToConstant:sidebarWidth],
        ]];
    } else {
        [NSLayoutConstraint activateConstraints:@[
            [sidebar.leadingAnchor constraintEqualToAnchor:launcher.leadingAnchor],
            [sidebar.trailingAnchor constraintEqualToAnchor:launcher.trailingAnchor],
            [sidebar.topAnchor constraintEqualToAnchor:launcher.topAnchor],
            [sidebar.heightAnchor constraintEqualToConstant:172],
        ]];
    }

    UIImageView *mark = (UIImageView *)logo(markSize);
    mark.translatesAutoresizingMaskIntoConstraints = NO;
    [sidebar addSubview:mark];
    if (landscapeRail) {
        [NSLayoutConstraint activateConstraints:@[
            [mark.topAnchor constraintEqualToAnchor:sidebar.topAnchor constant:14],
            [mark.centerXAnchor constraintEqualToAnchor:sidebar.centerXAnchor],
            [mark.widthAnchor constraintEqualToConstant:markSize],
            [mark.heightAnchor constraintEqualToConstant:markSize],
        ]];
    } else {
        [NSLayoutConstraint activateConstraints:@[
            [mark.topAnchor constraintEqualToAnchor:sidebar.topAnchor constant:10],
            [mark.leadingAnchor constraintEqualToAnchor:sidebar.leadingAnchor constant:16],
            [mark.widthAnchor constraintEqualToConstant:markSize],
            [mark.heightAnchor constraintEqualToConstant:markSize],
        ]];
    }

    UIScrollView *navigation = (UIScrollView *)[self tabNavigation:landscapeRail];
    [sidebar addSubview:navigation];
    UIView *resume = [UIView new];
    resume.backgroundColor = rgb(0x123628);
    resume.layer.cornerRadius = 16;
    resume.clipsToBounds = YES;
    [sidebar addSubview:resume];

    UIView *resumeDot = [UIView new];
    resumeDot.backgroundColor = GOOD;
    resumeDot.layer.cornerRadius = 5;
    resumeDot.layer.shadowColor = GOOD.CGColor;
    resumeDot.layer.shadowOpacity = .65;
    resumeDot.layer.shadowRadius = 6;
    resumeDot.layer.shadowOffset = CGSizeZero;
    [resumeDot.widthAnchor constraintEqualToConstant:10].active = YES;
    [resumeDot.heightAnchor constraintEqualToConstant:10].active = YES;
    UIStackView *resumeText = stack(UILayoutConstraintAxisVertical, 3, @[
        text(@"Resume", 14, UIFontWeightSemibold, UIColor.whiteColor),
        text(@"Steam", 13, UIFontWeightRegular, SOFT),
    ]);
    resumeText.alignment = UIStackViewAlignmentCenter;
    UIStackView *resumeContents = stack(UILayoutConstraintAxisVertical, 8, @[resumeDot, resumeText]);
    resumeContents.alignment = UIStackViewAlignmentCenter;
    resumeContents.translatesAutoresizingMaskIntoConstraints = NO;
    [resume addSubview:resumeContents];
    resume.translatesAutoresizingMaskIntoConstraints = NO;
    navigation.translatesAutoresizingMaskIntoConstraints = NO;
    if (landscapeRail) {
        [NSLayoutConstraint activateConstraints:@[
            [navigation.leadingAnchor constraintEqualToAnchor:sidebar.leadingAnchor constant:5],
            [navigation.trailingAnchor constraintEqualToAnchor:sidebar.trailingAnchor constant:-5],
            [navigation.topAnchor constraintEqualToAnchor:mark.bottomAnchor constant:12],
            [navigation.bottomAnchor constraintEqualToAnchor:resume.topAnchor constant:-12],
            [resume.leadingAnchor constraintEqualToAnchor:sidebar.leadingAnchor constant:10],
            [resume.trailingAnchor constraintEqualToAnchor:sidebar.trailingAnchor constant:-10],
            [resume.bottomAnchor constraintEqualToAnchor:sidebar.bottomAnchor constant:-10],
            [resume.heightAnchor constraintEqualToConstant:resumeHeight],
        ]];
    } else {
        [NSLayoutConstraint activateConstraints:@[
            [navigation.leadingAnchor constraintEqualToAnchor:sidebar.leadingAnchor constant:8],
            [navigation.trailingAnchor constraintEqualToAnchor:sidebar.trailingAnchor constant:-8],
            [navigation.topAnchor constraintEqualToAnchor:mark.bottomAnchor constant:4],
            [navigation.bottomAnchor constraintEqualToAnchor:resume.topAnchor constant:-4],
            [resume.trailingAnchor constraintEqualToAnchor:sidebar.trailingAnchor constant:-12],
            [resume.bottomAnchor constraintEqualToAnchor:sidebar.bottomAnchor constant:-6],
            [resume.widthAnchor constraintEqualToConstant:116],
            [resume.heightAnchor constraintEqualToConstant:resumeHeight],
        ]];
    }
    [NSLayoutConstraint activateConstraints:@[
        [resumeContents.centerXAnchor constraintEqualToAnchor:resume.centerXAnchor],
        [resumeContents.centerYAnchor constraintEqualToAnchor:resume.centerYAnchor],
    ]];

    UIView *hero = [UIView new];
    hero.backgroundColor = rgb(0x34383E);
    [launcher addSubview:hero];
    hero.translatesAutoresizingMaskIntoConstraints = NO;
    if (landscapeRail) {
        [NSLayoutConstraint activateConstraints:@[
            [hero.leadingAnchor constraintEqualToAnchor:sidebar.trailingAnchor],
            [hero.trailingAnchor constraintEqualToAnchor:launcher.trailingAnchor],
            [hero.topAnchor constraintEqualToAnchor:launcher.topAnchor],
            [hero.bottomAnchor constraintEqualToAnchor:launcher.bottomAnchor],
        ]];
    } else {
        [NSLayoutConstraint activateConstraints:@[
            [hero.leadingAnchor constraintEqualToAnchor:launcher.leadingAnchor],
            [hero.trailingAnchor constraintEqualToAnchor:launcher.trailingAnchor],
            [hero.topAnchor constraintEqualToAnchor:sidebar.bottomAnchor],
            [hero.bottomAnchor constraintEqualToAnchor:launcher.bottomAnchor],
        ]];
    }

    CGFloat heroWidth = MAX(1, landscapeRail ? screenWidth - sidebarWidth : screenWidth);
    CGFloat heroHeight = MAX(1, screenHeight - 32 - (landscapeRail ? 0 : 172));
    UIPanGestureRecognizer *pageSwipe = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(pageSwiped:)];
    pageSwipe.delegate = self;
    [hero addGestureRecognizer:pageSwipe];
    NSArray<NSDictionary *> *steamGames = airdeck_steam_games();
    // DroidDeck SteamHome.TiltedWall, as in the original: the whole wall is rotated
    // -13 degrees, portrait capsules 112x168pt with a 14pt gap and 10pt corners, in
    // columns that drift slowly (40s per run, 75s when the library is empty). Capsules
    // cycle the library with the (c*5 + i*3) % count stride so neighbours differ.
    // WallFade is a dark gradient scrim at the bottom (bottomWhenTall), stronger than
    // a flat tint; here a vertical black gradient 0 -> .55 over the lower half.
    {
        CGFloat capW = 112, capH = 168, gap = 14;
        CGFloat tilt = 13.0 * M_PI / 180.0, cosT = cos(tilt), sinT = sin(tilt);
        CGFloat wallW = (heroWidth * cosT + heroHeight * sinT) * 1.1;
        CGFloat wallH = MAX(heroHeight * 2.4, (heroWidth * sinT + heroHeight * cosT) * 1.1);
        NSInteger columns = (NSInteger)((wallW + gap) / (capW + gap)) + 1;
        NSInteger perRun = (NSInteger)((wallH + gap) / (capH + gap)) + 1;
        UIView *wall = [UIView new];
        wall.backgroundColor = rgb(0x34383E);
        wall.translatesAutoresizingMaskIntoConstraints = NO;
        wall.transform = CGAffineTransformMakeRotation(-tilt);
        [hero addSubview:wall];
        [NSLayoutConstraint activateConstraints:@[
            [wall.centerXAnchor constraintEqualToAnchor:hero.centerXAnchor],
            [wall.centerYAnchor constraintEqualToAnchor:hero.centerYAnchor],
            [wall.widthAnchor constraintEqualToConstant:wallW],
            [wall.heightAnchor constraintEqualToConstant:wallH],
        ]];
        NSInteger count = (NSInteger)steamGames.count;
        for (NSInteger c = 0; c < columns; c++) {
            UIView *column = [UIView new];
            column.clipsToBounds = NO;
            column.translatesAutoresizingMaskIntoConstraints = NO;
            [wall addSubview:column];
            [NSLayoutConstraint activateConstraints:@[
                [column.leadingAnchor constraintEqualToAnchor:wall.leadingAnchor constant:c * (capW + gap)],
                [column.topAnchor constraintEqualToAnchor:wall.topAnchor],
                [column.widthAnchor constraintEqualToConstant:capW],
                [column.heightAnchor constraintEqualToConstant:wallH],
            ]];
            for (NSInteger i = 0; i < perRun * 2; i++) {
                NSInteger idx = count ? (c * 5 + i * 3) % count : -1;
                UIView *tile = idx >= 0 ? airdeck_game_card(steamGames[idx], NO) : gamePlaceholderCard(rgb(0x555A62));
                tile.translatesAutoresizingMaskIntoConstraints = NO;
                [column addSubview:tile];
                [NSLayoutConstraint activateConstraints:@[
                    [tile.leadingAnchor constraintEqualToAnchor:column.leadingAnchor],
                    [tile.topAnchor constraintEqualToAnchor:column.topAnchor constant:i * (capH + gap)],
                    [tile.widthAnchor constraintEqualToConstant:capW],
                    [tile.heightAnchor constraintEqualToConstant:capH],
                ]];
            }
            // Slow drift: even columns rise, odd columns fall, one full run per period.
            if (!UIAccessibilityIsReduceMotionEnabled()) {
                CGFloat run = perRun * (capH + gap);
                CABasicAnimation *drift = [CABasicAnimation animationWithKeyPath:@"transform.translation.y"];
                drift.fromValue = c % 2 == 0 ? @0 : @(-run);
                drift.toValue = c % 2 == 0 ? @(-run) : @0;
                drift.duration = count ? 40 : 75;
                drift.repeatCount = HUGE_VALF;
                drift.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
                [column.layer addAnimation:drift forKey:[NSString stringWithFormat:@"airdeck.wall.drift.%ld", (long)c]];
            }
        }
    }

    UIView *shade = [UIView new];
    shade.backgroundColor = UIColor.clearColor;
    [hero addSubview:shade];
    shade.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [shade.leadingAnchor constraintEqualToAnchor:hero.leadingAnchor], [shade.trailingAnchor constraintEqualToAnchor:hero.trailingAnchor],
        [shade.topAnchor constraintEqualToAnchor:hero.topAnchor], [shade.bottomAnchor constraintEqualToAnchor:hero.bottomAnchor],
    ]];
    // WallFade scrim: transparent at top, darkening toward the bottom so the title,
    // Play button and status row stay readable over the wall.
    CAGradientLayer *fade = [CAGradientLayer layer];
    fade.colors = @[(id)[UIColor clearColor].CGColor, (id)[UIColor colorWithWhite:0 alpha:.55].CGColor];
    fade.locations = @[@.35, @1];
    fade.frame = CGRectMake(0, 0, heroWidth, heroHeight);
    [shade.layer addSublayer:fade];

    CGFloat edge = MAX(18, MIN(48, heroWidth * .052));
    CGFloat gearSize = MAX(48, MIN(60, heroWidth * .16));
    CGFloat playWidth = MAX(136, MIN(236, heroWidth - 2 * edge - gearSize - 12));
    CGFloat lowerInset = MAX(26, MIN(72, heroHeight * .09));
    UILabel *title = text(@"Steam", MAX(34, MIN(64, heroWidth * .055)), UIFontWeightBold, UIColor.whiteColor);
    title.adjustsFontSizeToFitWidth = YES;
    title.minimumScaleFactor = .72;
    title.numberOfLines = 1;

    UIButtonConfiguration *playLook = UIButtonConfiguration.filledButtonConfiguration;
    playLook.title = off ? @"Turn on VPN" : @"Play Steam";
    playLook.image = [UIImage systemImageNamed:off ? @"arrow.clockwise" : @"play.fill"];
    playLook.imagePlacement = NSDirectionalRectEdgeLeading;
    playLook.imagePadding = 11;
    playLook.contentInsets = NSDirectionalEdgeInsetsMake(12, 16, 12, 16);
    playLook.baseBackgroundColor = UIColor.whiteColor;
    playLook.baseForegroundColor = rgb(0x111315);
    playLook.cornerStyle = UIButtonConfigurationCornerStyleFixed;
    UIButton *play = [UIButton buttonWithConfiguration:playLook primaryAction:nil];
    [play addAction:[UIAction actionWithHandler:^(UIAction *action) {
        if (off) {
            if (can_open(@"localdevvpn://")) [self connectLocalDevVPN];
            else if (can_open(@"clashmi://")) open_page(@"clashmi://connect");
            else [self connectLocalDevVPN];
        }
        else { self.problem = nil; [self go:true]; [self ask]; }
    }] forControlEvents:UIControlEventTouchUpInside];
    pressMotion(play);
    [play.widthAnchor constraintEqualToConstant:playWidth].active = YES;
    [play.heightAnchor constraintEqualToConstant:58].active = YES;

    UIButtonConfiguration *settingsLook = UIButtonConfiguration.tintedButtonConfiguration;
    settingsLook.image = [UIImage systemImageNamed:@"gearshape.fill"];
    settingsLook.baseBackgroundColor = [UIColor colorWithWhite:1 alpha:.08];
    settingsLook.baseForegroundColor = UIColor.whiteColor;
    settingsLook.cornerStyle = UIButtonConfigurationCornerStyleFixed;
    settingsLook.contentInsets = NSDirectionalEdgeInsetsZero;
    settingsLook.background.strokeColor = [UIColor colorWithWhite:1 alpha:.20];
    settingsLook.background.strokeWidth = 1;
    UIButton *settings = [UIButton buttonWithConfiguration:settingsLook primaryAction:nil];
    [settings addAction:[UIAction actionWithHandler:^(UIAction *action) { [self chooseTab:@"setup"]; }]
     forControlEvents:UIControlEventTouchUpInside];
    pressMotion(settings);
    [settings.widthAnchor constraintEqualToConstant:gearSize].active = YES;
    [settings.heightAnchor constraintEqualToConstant:58].active = YES;

    UIStackView *actions = stack(UILayoutConstraintAxisHorizontal, 12, @[play, settings]);
    actions.alignment = UIStackViewAlignmentCenter;
    UIStackView *cta = stack(UILayoutConstraintAxisVertical, 6, @[actions]);
    cta.alignment = UIStackViewAlignmentLeading;
    if (off) [cta addArrangedSubview:[self link:@"Add the profile again" does:^{ [self addProfile]; }]];
    cta.hidden = self.broken;
    cta.translatesAutoresizingMaskIntoConstraints = NO;
    [hero addSubview:cta];

    status.translatesAutoresizingMaskIntoConstraints = NO;
    [hero addSubview:status];
    [status setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [NSLayoutConstraint activateConstraints:@[
        [status.topAnchor constraintEqualToAnchor:hero.topAnchor constant:MAX(12, screenHeight * .025)],
        [status.trailingAnchor constraintEqualToAnchor:hero.trailingAnchor constant:-edge],
        [status.leadingAnchor constraintGreaterThanOrEqualToAnchor:hero.leadingAnchor constant:edge],
        [status.widthAnchor constraintLessThanOrEqualToAnchor:hero.widthAnchor multiplier:.76],
        [cta.leadingAnchor constraintEqualToAnchor:hero.leadingAnchor constant:edge],
        [cta.bottomAnchor constraintEqualToAnchor:hero.bottomAnchor constant:-lowerInset],
        [cta.trailingAnchor constraintLessThanOrEqualToAnchor:hero.trailingAnchor constant:-edge],
    ]];

    if ([self.selectedTab isEqualToString:@"steam"]) {
        title.translatesAutoresizingMaskIntoConstraints = NO;
        [hero addSubview:title];
        [NSLayoutConstraint activateConstraints:@[
            [title.leadingAnchor constraintEqualToAnchor:hero.leadingAnchor constant:edge],
            [title.trailingAnchor constraintLessThanOrEqualToAnchor:hero.trailingAnchor constant:-edge],
            [title.bottomAnchor constraintEqualToAnchor:cta.topAnchor constant:-16],
        ]];
    } else {
        UIScrollView *sectionScroll = [UIScrollView new];
        sectionScroll.showsVerticalScrollIndicator = NO;
        sectionScroll.alwaysBounceVertical = YES;
        UIStackView *details = stack(UILayoutConstraintAxisVertical, 12, @[]);
        details.translatesAutoresizingMaskIntoConstraints = NO;
        [sectionScroll addSubview:details];
        sectionScroll.translatesAutoresizingMaskIntoConstraints = NO;
        [hero addSubview:sectionScroll];
        [NSLayoutConstraint activateConstraints:@[
            [details.leadingAnchor constraintEqualToAnchor:sectionScroll.contentLayoutGuide.leadingAnchor],
            [details.trailingAnchor constraintEqualToAnchor:sectionScroll.contentLayoutGuide.trailingAnchor],
            [details.topAnchor constraintEqualToAnchor:sectionScroll.contentLayoutGuide.topAnchor],
            [details.bottomAnchor constraintEqualToAnchor:sectionScroll.contentLayoutGuide.bottomAnchor],
            [details.widthAnchor constraintEqualToAnchor:sectionScroll.frameLayoutGuide.widthAnchor],
            [sectionScroll.leadingAnchor constraintEqualToAnchor:hero.leadingAnchor constant:edge],
            [sectionScroll.trailingAnchor constraintEqualToAnchor:hero.trailingAnchor constant:-edge],
            [sectionScroll.topAnchor constraintEqualToAnchor:hero.topAnchor constant:MAX(74, screenHeight * .12)],
            [sectionScroll.bottomAnchor constraintEqualToAnchor:cta.topAnchor constant:-18],
        ]];
        self.drawing = details;
        [self drawSelectedTab];
        self.drawing = nil;
    }
}

// Doing

- (void)go:(bool)starting {
    self.starting = starting;
    self.doing.text = @"Starting Steam";
    [self refresh];
    [self setNeedsUpdateOfSupportedInterfaceOrientations];
}
- (void)stop:(NSString *)problem {
    self.problem = problem;
    [self go:false];
}
- (void)reset:(bool)steam {
    unlock_forget();
    for (NSString *key in @[@"setUp", @"vpnProfile", @"unlockItself", @"startAtOnce", @"autoJITOnLoopback"]) [SAVED removeObjectForKey:key];
    if (steam) valve_forget();
    self.vpn = -1;
    self.problem = nil;
    [self refresh];
}
- (void)addProfile { [SAVED setBool:YES forKey:@"vpnProfile"]; open_page(VPN_PROFILE); }
- (void)connectLocalDevVPN {
    if (!can_open(@"localdevvpn://")) {
        self.problem = @"Install LocalDevVPN, then tap this again. AirDeck will return here and use your saved pairing when loopback is reachable.";
        self.drawn = nil;
        [self refresh];
        return;
    }
    self.problem = nil;
    [self refresh];
    open_page(@"localdevvpn://enable?scheme=airdeck");
}
- (void)pair {
    pair_begin(^{ open_page(@"App-prefs:"); }, ^(NSString *problem) {
        self.problem = problem;
        self.drawn = nil;
        [self refresh];
    });
}
// The app's own helper
- (void)askHelper {
    if (self.asking) return;
    self.asking = true;
    unlock_ask(^(int outcome) {
        if (outcome < 0) { self.doing.text = @"Downloading Apple's developer image (20 MB)"; return; }
        self.asking = false;
        shell_note("unlock: %d", outcome);
        if (outcome == UNLOCK_DONE) return;
        if (outcome == UNLOCK_NOT_REACHED) self.vpn = 0;
        if (outcome == UNLOCK_NOT_PAIRED) unlock_forget();
        [self stop:outcome == UNLOCK_NOT_PAIRED ? NOT_PAIRED
            : outcome == UNLOCK_NEEDS_IMAGE ? @"Apple's developer image could not be downloaded. Check the internet connection."
            : outcome == UNLOCK_FAILED ? [NSString stringWithFormat:@"The app could not unlock itself.\n%s", shell_last_note()] : nil];
    });
}
- (void)download {
    if (self.busy) return;
    self.busy = true;
    self.problem = nil;
    [self refresh];
    UIApplication.sharedApplication.idleTimerDisabled = YES;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        const double wine = windows_here() ? 0 : valve_here() ? 1 : .14;  // its part of all that is to come
        Tell tell = ^(double part) { dispatch_async(dispatch_get_main_queue(), ^{
            [self.bar setProgress:part animated:YES];
            self.amount.text = part < .999 ? [NSString stringWithFormat:@"Downloading, %.0f%%", part * 100] : @"Unpacking";
        }); };
        bool windows = windows_here() || windows_download(^(double part) { tell(part * wine); });
        bool steam = valve_here() || (windows && valve_download(^(double part) { tell(wine + part * (1 - wine)); }));
        dispatch_async(dispatch_get_main_queue(), ^{
            self.busy = false;
            UIApplication.sharedApplication.idleTimerDisabled = NO;
            self.problem = !windows ? @"Wine could not be downloaded. Check the internet connection and the free space, and try again."
                : !steam ? @"Steam could not be downloaded. Check the internet connection and try again; what is there already is kept." : nil;
            [self refresh];
        });
    });
}
// StikDebug gets the script with the request, so nothing has to be set up in it. It comes back to this app by itself.
- (void)ask {
    if ([self own]) { [self askHelper]; return; }
    NSData *script = [NSData dataWithContentsOfFile:[NSBundle.mainBundle pathForResource:@"unlock" ofType:@"js"]];
    NSString *code = [[[script base64EncodedStringWithOptions:0] stringByReplacingOccurrencesOfString:@"+" withString:@"-"] stringByReplacingOccurrencesOfString:@"/" withString:@"_"];
    code = [code stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"="]];
    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"stikdebug://enable-jit?bundle-id=%@&pid=%d&script-name=AirDeck&script-data=%@", NSBundle.mainBundle.bundleIdentifier, getpid(), code]];
    self.doing.text = @"Waiting for StikDebug";
    [UIApplication.sharedApplication openURL:url options:@{} completionHandler:^(BOOL opened) {
        if (!opened) [self stop:@"StikDebug did not open."];
    }];
}
- (void)start {
    if (self.started || self.busy) return;
    if (!self.starting) [self go:true];
    self.started = true;
    [self.watch invalidate];
    NSString *steam = [NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES)[0] stringByAppendingPathComponent:@"home/Steam"];
    dispatch_async(dispatch_get_main_queue(), ^{  // after this screen has been drawn
        NSString *valve = valve_use(steam);
        if (valve) [self startSteam:valve in:self.view.window tries:20];
        else [self failed:@"Steam's files could not be put in place. There may be too little space." in:self.view.window];
    });
}
// Steam takes its size from the window, so it waits until that lies down.
- (void)startSteam:(NSString *)valve in:(UIWindow *)w tries:(int)tries {
    if (w.bounds.size.height > w.bounds.size.width && tries) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 10), dispatch_get_main_queue(), ^{ [self startSteam:valve in:w tries:tries - 1]; });
        return;
    }
    UIViewController *plain = [Screen new];
    plain.view.backgroundColor = BACK;
    w.rootViewController = plain;
    NSString *problem = shell_start(w, valve);
    if (problem) [self failed:problem in:w];
}
// What went wrong, for the player and for whoever is asked about it. StikDebug lets go of the app, so that it can be asked again.
- (void)failed:(NSString *)problem in:(UIWindow *)w {
    NSString *detail = [NSString stringWithFormat:@"%s", shell_last_note()];
    shell_note("%s", problem.UTF8String);
    w.rootViewController = self;
    shell_leave_debugger();
    self.started = false;
    self.broken = shell_unlocked();
    [self stop:[NSString stringWithFormat:@"%@%@\n\nAirDeck %@ on %@\n%@", problem, self.broken ? @" Close the app and open it again." : @"",
                NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"], shell_device(), detail]];
    if (!self.broken) [self wait];
}
- (void)shareLog {
    NSURL *log = [NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask][0];
    NSMutableArray *files = [NSMutableArray new];
    for (NSString *name in @[@"shell-before.log", @"shell.log"]) {
        NSURL *file = [log URLByAppendingPathComponent:name];
        if ([file checkResourceIsReachableAndReturnError:nil]) [files addObject:file];
    }
    UIActivityViewController *a = [[UIActivityViewController alloc] initWithActivityItems:files applicationActivities:nil];
    a.popoverPresentationController.sourceView = self.view;
    [self presentViewController:a animated:YES completion:nil];
}
@end

@interface Shell : UIResponder <UIApplicationDelegate>
@property(nonatomic) UIWindow *window;
@end
@implementation Shell
- (BOOL)application:(UIApplication *)a didFinishLaunchingWithOptions:(NSDictionary *)o {
    [SAVED registerDefaults:@{@"controlsInGames": @YES, @"controlsInSteam": @NO, @"controlsSize": @1, @"controlsAlpha": @.6, @"controlsDeadZone": @.08, @"controlsTap": @YES, @"controlsRumble": @YES, @"autoJITOnLoopback": @YES}];
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [Setup new];
    [self.window makeKeyAndVisible];
    return YES;
}
- (BOOL)application:(UIApplication *)application openURL:(NSURL *)url options:(NSDictionary<UIApplicationOpenURLOptionsKey,id> *)options {
    if (![url.scheme isEqualToString:@"airdeck"]) return NO;
    [NSNotificationCenter.defaultCenter postNotificationName:@"AirDeckLocalVPNReturned" object:nil];
    return YES;
}
@end
int main(int argc, char **argv) {
    @autoreleasepool {
        shell_notes();
        return UIApplicationMain(argc, argv, nil, @"Shell");
    }
}
