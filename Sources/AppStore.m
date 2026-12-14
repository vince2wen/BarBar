#import "AppStore.h"

NSString * const BBChromeBundleIdentifier = @"com.google.Chrome";
static NSString * const BBDefaultsEntriesKey = @"barbar.addedApps.v1";

NSString * _Nullable BBAppIdentifierForRunningApplication(NSRunningApplication *app) {
    if (!app) return nil;
    if (app.bundleIdentifier.length > 0) {
        return [@"bid:" stringByAppendingString:app.bundleIdentifier];
    }
    if (app.bundleURL.path.length > 0) {
        return [@"url:" stringByAppendingString:app.bundleURL.path];
    }
    if (app.executableURL.path.length > 0) {
        return [@"exe:" stringByAppendingString:app.executableURL.path];
    }
    return nil;
}

BOOL BBEntryMatchesRunningApplication(BBAppEntry *entry, NSRunningApplication *app) {
    if (!entry || !app || app.terminated) return NO;
    if (entry.bundleIdentifier.length > 0 && app.bundleIdentifier.length > 0) {
        return [entry.bundleIdentifier isEqualToString:app.bundleIdentifier];
    }
    NSString *appID = BBAppIdentifierForRunningApplication(app);
    if (appID && [entry.identifier isEqualToString:appID]) return YES;
    if (entry.bundlePath.length > 0) {
        if (app.bundleURL.path.length > 0 && [entry.bundlePath isEqualToString:app.bundleURL.path]) return YES;
        if (app.executableURL.path.length > 0 && [entry.bundlePath isEqualToString:app.executableURL.path]) return YES;
    }
    return NO;
}

@implementation BBAppEntry

- (BOOL)isChrome {
    return [self.bundleIdentifier isEqualToString:BBChromeBundleIdentifier];
}

- (NSDictionary *)toDictionary {
    NSMutableDictionary *d = [NSMutableDictionary dictionary];
    if (self.identifier) d[@"identifier"] = self.identifier;
    if (self.bundleIdentifier) d[@"bundleIdentifier"] = self.bundleIdentifier;
    if (self.bundlePath) d[@"bundlePath"] = self.bundlePath;
    if (self.displayName) d[@"displayName"] = self.displayName;
    return d;
}

+ (nullable instancetype)fromDictionary:(NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return nil;
    NSString *identifier = dict[@"identifier"];
    if (![identifier isKindOfClass:[NSString class]] || identifier.length == 0) return nil;
    BBAppEntry *entry = [BBAppEntry new];
    entry.identifier = identifier;
    if ([dict[@"bundleIdentifier"] isKindOfClass:[NSString class]]) entry.bundleIdentifier = dict[@"bundleIdentifier"];
    if ([dict[@"bundlePath"] isKindOfClass:[NSString class]]) entry.bundlePath = dict[@"bundlePath"];
    if ([dict[@"displayName"] isKindOfClass:[NSString class]] && [dict[@"displayName"] length] > 0) {
        entry.displayName = dict[@"displayName"];
    } else {
        entry.displayName = entry.bundleIdentifier ?: entry.identifier;
    }
    return entry;
}

+ (nullable instancetype)entryFromRunningApplication:(NSRunningApplication *)app {
    NSString *identifier = BBAppIdentifierForRunningApplication(app);
    if (!identifier) return nil;
    BBAppEntry *entry = [BBAppEntry new];
    entry.identifier = identifier;
    entry.bundleIdentifier = app.bundleIdentifier;
    entry.bundlePath = app.bundleURL.path ?: app.executableURL.path;
    entry.displayName = app.localizedName.length > 0 ? app.localizedName : (app.bundleIdentifier ?: identifier);
    return entry;
}

+ (instancetype)chromeDefaultEntry {
    BBAppEntry *entry = [BBAppEntry new];
    entry.identifier = [@"bid:" stringByAppendingString:BBChromeBundleIdentifier];
    entry.bundleIdentifier = BBChromeBundleIdentifier;
    entry.bundlePath = @"/Applications/Google Chrome.app";
    entry.displayName = @"Google Chrome";
    return entry;
}

@end

@implementation BBManageItem
@end

@implementation BBAppStore {
    NSUserDefaults *_defaults;
    NSMutableArray<BBAppEntry *> *_entries;
}

+ (instancetype)sharedStore {
    static BBAppStore *store = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        store = [[BBAppStore alloc] initWithUserDefaults:NSUserDefaults.standardUserDefaults];
    });
    return store;
}

- (instancetype)initWithUserDefaults:(NSUserDefaults *)defaults {
    self = [super init];
    if (!self) return nil;
    _defaults = defaults ?: NSUserDefaults.standardUserDefaults;
    _entries = [NSMutableArray array];
    [self load];
    return self;
}

- (void)load {
    [_entries removeAllObjects];
    id raw = [_defaults objectForKey:BBDefaultsEntriesKey];
    if (!raw) {
        // First run: pre-select Google Chrome so existing Chrome prototype behavior works out of the box.
        [_entries addObject:[BBAppEntry chromeDefaultEntry]];
        return;
    }
    if (![raw isKindOfClass:[NSArray class]]) return;
    NSMutableSet<NSString *> *seen = [NSMutableSet set];
    for (id item in (NSArray *)raw) {
        BBAppEntry *entry = [BBAppEntry fromDictionary:item];
        if (entry && ![seen containsObject:entry.identifier]) {
            [seen addObject:entry.identifier];
            [_entries addObject:entry];
        }
    }
}

- (void)save {
    NSMutableArray *serialized = [NSMutableArray arrayWithCapacity:_entries.count];
    for (BBAppEntry *entry in _entries) {
        [serialized addObject:[entry toDictionary]];
    }
    [_defaults setObject:serialized forKey:BBDefaultsEntriesKey];
}

- (NSArray<BBAppEntry *> *)entries {
    @synchronized (self) {
        return [_entries copy];
    }
}

- (BOOL)containsIdentifier:(NSString *)identifier {
    if (!identifier.length) return NO;
    @synchronized (self) {
        for (BBAppEntry *entry in _entries) {
            if ([entry.identifier isEqualToString:identifier]) return YES;
        }
        return NO;
    }
}

- (void)addEntry:(BBAppEntry *)entry {
    if (!entry || !entry.identifier.length) return;
    @synchronized (self) {
        for (NSUInteger i = 0; i < _entries.count; i++) {
            if ([_entries[i].identifier isEqualToString:entry.identifier]) {
                // Refresh metadata (display name / bundle path) while keeping existing order.
                _entries[i] = entry;
                [self save];
                return;
            }
        }
        [_entries addObject:entry];
        [self save];
    }
}

- (void)removeIdentifier:(NSString *)identifier {
    if (!identifier.length) return;
    @synchronized (self) {
        NSIndexSet *matches = [_entries indexesOfObjectsPassingTest:^BOOL(BBAppEntry *obj, NSUInteger idx, BOOL *stop) {
            (void)idx; (void)stop;
            return [obj.identifier isEqualToString:identifier];
        }];
        if (matches.count > 0) {
            [_entries removeObjectsAtIndexes:matches];
        }
        [self save];
    }
}

- (BOOL)toggleEntry:(BBAppEntry *)entry {
    if (!entry || !entry.identifier.length) return NO;
    @synchronized (self) {
        if ([self containsIdentifier:entry.identifier]) {
            [self removeIdentifier:entry.identifier];
            return NO;
        } else {
            [self addEntry:entry];
            return YES;
        }
    }
}

- (BOOL)moveIdentifier:(NSString *)sourceIdentifier
    relativeToIdentifier:(NSString *)targetIdentifier
                 after:(BOOL)after {
    if (!sourceIdentifier.length || !targetIdentifier.length) return NO;
    if ([sourceIdentifier isEqualToString:targetIdentifier]) return NO;
    @synchronized (self) {
        NSUInteger srcIdx = NSNotFound;
        NSUInteger dstIdx = NSNotFound;
        for (NSUInteger i = 0; i < _entries.count; i++) {
            NSString *ident = _entries[i].identifier;
            if (srcIdx == NSNotFound && [ident isEqualToString:sourceIdentifier]) srcIdx = i;
            if (dstIdx == NSNotFound && [ident isEqualToString:targetIdentifier]) dstIdx = i;
        }
        if (srcIdx == NSNotFound || dstIdx == NSNotFound) return NO;

        BBAppEntry *moving = _entries[srcIdx];
        [_entries removeObjectAtIndex:srcIdx];
        // Re-locate target after removal so indices stay exact.
        NSUInteger newDstIdx = NSNotFound;
        for (NSUInteger i = 0; i < _entries.count; i++) {
            if ([_entries[i].identifier isEqualToString:targetIdentifier]) {
                newDstIdx = i;
                break;
            }
        }
        if (newDstIdx == NSNotFound) {
            [_entries insertObject:moving atIndex:MIN(srcIdx, _entries.count)];
            return NO;
        }
        NSUInteger insertIdx = after ? (newDstIdx + 1) : newDstIdx;
        if (insertIdx > _entries.count) insertIdx = _entries.count;
        [_entries insertObject:moving atIndex:insertIdx];
        if (insertIdx == srcIdx) return NO;
        [self save];
        return YES;
    }
}

static NSImage *iconForEntry(BBAppEntry *entry, NSRunningApplication * _Nullable running) {
    if (running.icon) return running.icon;
    NSWorkspace *ws = NSWorkspace.sharedWorkspace;
    if (entry.bundlePath.length > 0 && [NSFileManager.defaultManager fileExistsAtPath:entry.bundlePath]) {
        return [ws iconForFile:entry.bundlePath];
    }
    if (entry.bundleIdentifier.length > 0) {
        NSURL *url = [ws URLForApplicationWithBundleIdentifier:entry.bundleIdentifier];
        if (url.path.length > 0) return [ws iconForFile:url.path];
    }
    return [NSImage imageWithSystemSymbolName:@"app.dashed" accessibilityDescription:entry.displayName];
}

- (NSArray<BBManageItem *> *)manageItems {
    NSArray<BBAppEntry *> *saved = [self entries];
    pid_t selfPID = NSProcessInfo.processInfo.processIdentifier;
    NSString *selfBundleID = NSBundle.mainBundle.bundleIdentifier;

    NSMutableArray<NSRunningApplication *> *runningRegular = [NSMutableArray array];
    for (NSRunningApplication *app in NSWorkspace.sharedWorkspace.runningApplications) {
        if (app.terminated) continue;
        if (app.activationPolicy != NSApplicationActivationPolicyRegular) continue;
        if (app.processIdentifier == selfPID) continue;
        if (selfBundleID.length > 0 && [app.bundleIdentifier isEqualToString:selfBundleID]) continue;
        [runningRegular addObject:app];
    }

    NSMutableArray<BBManageItem *> *result = [NSMutableArray array];
    NSMutableSet<NSString *> *listedIDs = [NSMutableSet set];

    // 1. All saved entries first (in user's order), even if not currently running, so user can always uncheck them.
    for (BBAppEntry *entry in saved) {
        NSRunningApplication *matched = nil;
        for (NSRunningApplication *app in runningRegular) {
            if (BBEntryMatchesRunningApplication(entry, app)) {
                matched = app;
                break;
            }
        }
        BBManageItem *item = [BBManageItem new];
        if (matched) {
            BBAppEntry *fresh = [BBAppEntry entryFromRunningApplication:matched];
            item.entry = fresh ?: entry;
            item.running = YES;
        } else {
            item.entry = entry;
            item.running = NO;
        }
        item.added = YES;
        item.icon = iconForEntry(item.entry, matched);
        [result addObject:item];
        [listedIDs addObject:entry.identifier];
    }

    // 2. Remaining currently running regular desktop apps, sorted by localized display name.
    NSMutableArray<BBManageItem *> *others = [NSMutableArray array];
    for (NSRunningApplication *app in runningRegular) {
        BBAppEntry *entry = [BBAppEntry entryFromRunningApplication:app];
        if (!entry || [listedIDs containsObject:entry.identifier]) continue;
        [listedIDs addObject:entry.identifier];

        BBManageItem *item = [BBManageItem new];
        item.entry = entry;
        item.added = NO;
        item.running = YES;
        item.icon = iconForEntry(entry, app);
        [others addObject:item];
    }

    [others sortUsingComparator:^NSComparisonResult(BBManageItem *a, BBManageItem *b) {
        return [a.entry.displayName localizedCaseInsensitiveCompare:b.entry.displayName];
    }];

    [result addObjectsFromArray:others];
    return result;
}

@end
