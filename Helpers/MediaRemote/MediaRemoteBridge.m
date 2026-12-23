// Magic Notch 미디어 도우미.
//
// macOS 15.4부터 서드파티 앱은 MediaRemote(시스템 '지금 재생 중')를 읽을 수 없다. Apple이 서명한
// /usr/bin/perl 안에서는 아직 읽을 수 있어서, 앱은 perl로 이 라이브러리를 불러 mn_bridge_run을 실행한다
// (NowPlayingBridge.swift). 덕분에 Music·Spotify뿐 아니라 브라우저(YouTube 등)도 노치에 나온다.
//
// 출력: 재생 정보가 바뀔 때마다 표준 출력에 JSON 한 줄
//   {"bundle", "parent", "title", "artist", "album", "duration", "elapsed", "rate", "timestamp",
//    "playing", "artworkID", "artwork"(base64, 표지가 바뀔 때만)}  재생 중인 것이 없으면 {"empty": true}
// 입력: 표준 입력으로 한 줄 명령  play | pause | toggle | next | previous | seek <초> | refresh | artwork
// 표준 입력이 닫히면(앱이 끝나면) 함께 끝난다.
#import <Foundation/Foundation.h>
#include <dlfcn.h>
#include <stdio.h>

typedef void (*MRGetInfo)(dispatch_queue_t, void (^)(CFDictionaryRef));
typedef void (*MRGetIsPlaying)(dispatch_queue_t, void (^)(Boolean));
typedef void (*MRGetClient)(dispatch_queue_t, void (^)(id));
typedef CFStringRef (*MRClientString)(id);
typedef void (*MRRegister)(dispatch_queue_t);
typedef Boolean (*MRSendCommand)(int, CFDictionaryRef);
typedef void (*MRSetElapsed)(double);

static MRGetInfo getInfo;
static MRGetIsPlaying getIsPlaying;
static MRGetClient getClient;
static MRClientString clientBundleID, clientParentBundleID;
static MRSendCommand sendCommand;
static MRSetElapsed setElapsed;

static NSString *lastArtworkKey;
/// 마지막으로 표지를 보낸 곡
static NSString *lastArtworkTrackKey;
static NSString *lastLine;
/// 표지를 기다리며 다시 읽은 횟수 (곡마다 센다)
static NSString *retryTrackKey;
static int artworkRetries;

static void emit(NSDictionary *object) {
    NSData *data = [NSJSONSerialization dataWithJSONObject:object options:0 error:nil];
    if (!data) return;
    NSString *line = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if ([line isEqualToString:lastLine]) return;   // 같은 내용은 다시 보내지 않는다
    lastLine = line;
    fprintf(stdout, "%s\n", line.UTF8String);
    fflush(stdout);
}

static id value(NSDictionary *info, NSString *suffix) {
    return info[[@"kMRMediaRemoteNowPlayingInfo" stringByAppendingString:suffix]];
}

static void refresh(void);

static void publish(NSDictionary *info, NSString *bundle, NSString *parent, BOOL playing) {
    NSString *title = value(info, @"Title");
    if (title.length == 0) {
        lastArtworkKey = nil;
        lastArtworkTrackKey = nil;
        emit(@{@"empty": @YES});
        return;
    }
    NSMutableDictionary *out = [NSMutableDictionary dictionary];
    out[@"bundle"] = bundle ?: @"";
    out[@"parent"] = parent ?: @"";
    out[@"title"] = title;
    out[@"artist"] = value(info, @"Artist") ?: @"";
    out[@"album"] = value(info, @"Album") ?: @"";
    NSNumber *duration = value(info, @"Duration");
    if (duration) out[@"duration"] = duration;
    NSNumber *elapsed = value(info, @"ElapsedTime");
    if (elapsed) out[@"elapsed"] = elapsed;
    NSNumber *rate = value(info, @"PlaybackRate");
    out[@"rate"] = rate ?: @(playing ? 1 : 0);
    NSDate *timestamp = value(info, @"Timestamp");
    out[@"timestamp"] = @(timestamp ? timestamp.timeIntervalSince1970 : NSDate.date.timeIntervalSince1970);
    out[@"playing"] = @(playing);

    // 표지는 크기가 커서 바뀔 때만 보낸다. 표지가 있다고 하는데 데이터가 아직 없으면 잠시 뒤 다시 읽는다.
    NSData *artwork = value(info, @"ArtworkData");
    NSString *trackKey = [NSString stringWithFormat:@"%@|%@|%@|%@", bundle, title, out[@"artist"], out[@"album"]];
    if (![trackKey isEqualToString:retryTrackKey]) {
        retryTrackKey = trackKey;
        artworkRetries = 0;
    }
    if (artwork.length > 0) {
        NSString *key = [NSString stringWithFormat:@"%@|%lu|%lu", trackKey, (unsigned long)artwork.length, (unsigned long)artwork.hash];
        out[@"artworkID"] = key;
        if (![key isEqualToString:lastArtworkKey]) {
            out[@"artwork"] = [artwork base64EncodedStringWithOptions:0];
            lastArtworkKey = key;
            lastArtworkTrackKey = trackKey;
            lastLine = nil;
        }
    } else if ([trackKey isEqualToString:lastArtworkTrackKey] && lastArtworkKey) {
        // 같은 곡인데 이번 정보에만 표지가 빠졌다 (Spotify는 재생 위치만 바뀔 때 이렇게 보낸다).
        // 표지가 사라진 게 아니므로 이미 보낸 표지를 그대로 가리킨다.
        out[@"artworkID"] = lastArtworkKey;
    } else {
        out[@"artworkID"] = @"";
        BOOL expected = value(info, @"ArtworkMIMEType") != nil || value(info, @"ArtworkIdentifier") != nil;
        if (expected && artworkRetries < 5) {
            artworkRetries += 1;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * artworkRetries * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{ refresh(); });
        }
    }
    emit(out);
}

static void refresh(void) {
    getInfo(dispatch_get_main_queue(), ^(CFDictionaryRef cfInfo) {
        NSDictionary *info = [(__bridge NSDictionary *)cfInfo copy] ?: @{};
        getIsPlaying(dispatch_get_main_queue(), ^(Boolean playing) {
            if (!getClient || !clientBundleID) {
                publish(info, nil, nil, playing);
                return;
            }
            getClient(dispatch_get_main_queue(), ^(id client) {
                NSString *bundle = client ? (__bridge NSString *)clientBundleID(client) : nil;
                NSString *parent = (client && clientParentBundleID) ? (__bridge NSString *)clientParentBundleID(client) : nil;
                publish(info, bundle, parent, playing);
            });
        });
    });
}

static void handleCommand(NSString *line) {
    NSArray<NSString *> *parts = [line componentsSeparatedByString:@" "];
    NSString *name = parts.firstObject;
    // MRMediaRemoteCommand: 0 재생, 1 일시정지, 2 재생/일시정지, 4 다음, 5 이전
    if ([name isEqualToString:@"play"]) sendCommand(0, NULL);
    else if ([name isEqualToString:@"pause"]) sendCommand(1, NULL);
    else if ([name isEqualToString:@"toggle"]) sendCommand(2, NULL);
    else if ([name isEqualToString:@"next"]) sendCommand(4, NULL);
    else if ([name isEqualToString:@"previous"]) sendCommand(5, NULL);
    else if ([name isEqualToString:@"seek"] && parts.count > 1 && setElapsed) setElapsed(parts[1].doubleValue);
    else if ([name isEqualToString:@"refresh"]) { lastLine = nil; }
    else if ([name isEqualToString:@"artwork"]) { lastLine = nil; lastArtworkKey = nil; }   // 표지를 다시 보낸다
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ refresh(); });
}

static BOOL load(void) {
    void *mr = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_NOW);
    if (!mr) return NO;
    getInfo = (MRGetInfo)dlsym(mr, "MRMediaRemoteGetNowPlayingInfo");
    getIsPlaying = (MRGetIsPlaying)dlsym(mr, "MRMediaRemoteGetNowPlayingApplicationIsPlaying");
    getClient = (MRGetClient)dlsym(mr, "MRMediaRemoteGetNowPlayingClient");
    clientBundleID = (MRClientString)dlsym(mr, "MRNowPlayingClientGetBundleIdentifier");
    clientParentBundleID = (MRClientString)dlsym(mr, "MRNowPlayingClientGetParentAppBundleIdentifier");
    sendCommand = (MRSendCommand)dlsym(mr, "MRMediaRemoteSendCommand");
    setElapsed = (MRSetElapsed)dlsym(mr, "MRMediaRemoteSetElapsedTime");
    MRRegister registerForNotifications = (MRRegister)dlsym(mr, "MRMediaRemoteRegisterForNowPlayingNotifications");
    if (!getInfo || !getIsPlaying || !sendCommand || !registerForNotifications) return NO;
    registerForNotifications(dispatch_get_main_queue());
    return YES;
}

/// perl XSUB 형식으로 부른다 (인자는 쓰지 않는다). 돌아오지 않는다.
__attribute__((visibility("default")))
void mn_bridge_run(void *interpreter, void *cv) {
    @autoreleasepool {
        if (!load()) {
            fprintf(stdout, "{\"error\":\"unavailable\"}\n");
            fflush(stdout);
            exit(2);
        }
        NSArray *names = @[@"kMRMediaRemoteNowPlayingInfoDidChangeNotification",
                           @"kMRMediaRemoteNowPlayingApplicationIsPlayingDidChangeNotification",
                           @"kMRMediaRemoteNowPlayingApplicationDidChangeNotification",
                           @"kMRMediaRemoteNowPlayingApplicationClientStateDidChange"];
        for (NSString *name in names) {
            [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:NSOperationQueue.mainQueue
                                                        usingBlock:^(NSNotification *note) { refresh(); }];
        }
        // 명령은 별도 스레드에서 읽고 메인 큐에서 실행한다. 표준 입력이 닫히면 끝낸다.
        [NSThread detachNewThreadWithBlock:^{
            char buffer[256];
            while (fgets(buffer, sizeof buffer, stdin)) {
                NSString *line = [[NSString stringWithUTF8String:buffer]
                                  stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
                if (line.length == 0) continue;
                dispatch_async(dispatch_get_main_queue(), ^{ handleCommand(line); });
            }
            exit(0);
        }];
        fprintf(stdout, "{\"ready\":true}\n");
        fflush(stdout);
        refresh();
        CFRunLoopRun();
    }
}
