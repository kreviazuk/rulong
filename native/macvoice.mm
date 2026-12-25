// One-shot, local speech input for Maple Bay. No audio is written to disk.
// The sample path exercises the same conversion and recognition with a fixture
// and deliberately never reaches permission checks or an audio device.
#import <AVFoundation/AVFoundation.h>
#import <Foundation/Foundation.h>
#include <mach-o/dyld.h>
#include <algorithm>
#include <atomic>
#include <cmath>
#include <csignal>
#include <cstdio>
#include <cstring>
#include <memory>
#include <vector>

extern "C" {
struct VoskModel;
struct VoskRecognizer;
VoskModel *vosk_model_new(const char *);
void vosk_model_free(VoskModel *);
VoskRecognizer *vosk_recognizer_new(VoskModel *, float);
int vosk_recognizer_accept_waveform_s(VoskRecognizer *,const short *,int);
const char *vosk_recognizer_result(VoskRecognizer *);
const char *vosk_recognizer_final_result(VoskRecognizer *);
void vosk_recognizer_free(VoskRecognizer *);
void vosk_set_log_level(int);
}

static constexpr unsigned kSeconds=12;
static constexpr unsigned kTarget=16000;
static volatile sig_atomic_t submit=0;
static void finish(int) { submit=1; }

static NSString *modelPath() {
    uint32_t size=0;
    _NSGetExecutablePath(nullptr,&size);
    std::vector<char> path(size);
    if (!size || _NSGetExecutablePath(path.data(),&size)!=0) return nil;
    NSString *exe=[[NSFileManager defaultManager] stringWithFileSystemRepresentation:path.data()
                                                                         length:strlen(path.data())];
    return [[exe.stringByResolvingSymlinksInPath stringByDeletingLastPathComponent]
                   stringByAppendingPathComponent:@"vosk-model-small-en-us-0.15"];
}

static bool appendResult(NSMutableArray<NSString *> *phrases,const char *json) {
    if (!json) return false;
    NSData *data=[NSData dataWithBytes:json length:strlen(json)];
    id object=[NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (![object isKindOfClass:[NSDictionary class]]) return false;
    NSString *text=object[@"text"];
    if (![text isKindOfClass:[NSString class]]) return false;
    NSArray *words=[text componentsSeparatedByCharactersInSet:
                    [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    for (NSString *word in words) if (word.length) [phrases addObject:word];
    return true;
}

// Convert the captured PCM after stopping the input tap. The callback never
// blocks on model loading or decoding. This handles 44.1/48 kHz and Bluetooth.
static NSString *recognize(const float *samples, uint32_t count, double rate) {
    if (!count) return @"empty";
    AVAudioFormat *source=[[AVAudioFormat alloc] initStandardFormatWithSampleRate:rate channels:1];
    AVAudioFormat *target=[[AVAudioFormat alloc] initWithCommonFormat:AVAudioPCMFormatInt16
                                                         sampleRate:kTarget channels:1 interleaved:NO];
    AVAudioConverter *converter=[[AVAudioConverter alloc] initFromFormat:source toFormat:target];
    if (!converter) return @"error";
    AVAudioPCMBuffer *out=[[AVAudioPCMBuffer alloc] initWithPCMFormat:target
                                                        frameCapacity:(kSeconds+1)*kTarget];
    if (!out) return @"error";
    __block uint32_t pos=0;
    NSError *error=nil;
    AVAudioConverterOutputStatus status=[converter convertToBuffer:out error:&error
      withInputFromBlock:^AVAudioBuffer *(AVAudioPacketCount need, AVAudioConverterInputStatus *state) {
        const uint32_t n=std::min<uint32_t>(count-pos,need);
        if (!n) {
            *state=AVAudioConverterInputStatus_EndOfStream;
            return nil;
        }
        AVAudioPCMBuffer *in=[[AVAudioPCMBuffer alloc] initWithPCMFormat:source frameCapacity:n];
        in.frameLength=n;
        memcpy(in.floatChannelData[0],samples+pos,n*sizeof(float));
        pos+=n;
        *state=AVAudioConverterInputStatus_HaveData;
        return in;
    }];
    if (status==AVAudioConverterOutputStatus_Error || error || pos!=count) return @"error";
    if (!out.frameLength) return @"empty";
    NSString *path=modelPath();
    if (!path) return @"error";
    vosk_set_log_level(-1);
    std::unique_ptr<VoskModel,decltype(&vosk_model_free)> model(
        vosk_model_new(path.fileSystemRepresentation),vosk_model_free);
    if (!model) return @"error";
    std::unique_ptr<VoskRecognizer,decltype(&vosk_recognizer_free)> rec(
        vosk_recognizer_new(model.get(),kTarget),vosk_recognizer_free);
    if (!rec) return @"error";
    NSMutableArray<NSString *> *phrases=[NSMutableArray array];
    for (uint32_t i=0;i<out.frameLength;i+=3200) {
        int state=vosk_recognizer_accept_waveform_s(rec.get(),out.int16ChannelData[0]+i,
                                          std::min<uint32_t>(3200,out.frameLength-i));
        if (state<0) return @"error";
        if (state && !appendResult(phrases,vosk_recognizer_result(rec.get()))) return @"error";
    }
    if (!appendResult(phrases,vosk_recognizer_final_result(rec.get()))) return @"error";
    if (!phrases.count) return @"empty";
    return [@"heard:" stringByAppendingString:[phrases componentsJoinedByString:@" "]];
}

static NSString *sample(const char *name) {
    NSString *path=[[NSFileManager defaultManager] stringWithFileSystemRepresentation:name
                                                                             length:strlen(name)];
    NSFileHandle *file=[NSFileHandle fileHandleForReadingAtPath:path];
    if (!file) return @"error";
    constexpr uint32_t maxBytes=kSeconds*48000*2;
    NSData *data=[file readDataOfLength:maxBytes+1];
    [file closeFile];
    if (!data || data.length>maxBytes || data.length%2) return @"error";
    std::vector<float> pcm(data.length/2);
    const int16_t *values=static_cast<const int16_t *>(data.bytes);
    for (size_t i=0;i<pcm.size();++i) pcm[i]=values[i]/32768.f;
    return recognize(pcm.data(),(uint32_t)pcm.size(),48000.);
}

static bool permissionGranted() {
    AVAuthorizationStatus status=[AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeAudio];
    if (status==AVAuthorizationStatusAuthorized) return true;
    if (status!=AVAuthorizationStatusNotDetermined || submit) return false;
    dispatch_semaphore_t done=dispatch_semaphore_create(0);
    __block BOOL allowed=NO;
    [AVCaptureDevice requestAccessForMediaType:AVMediaTypeAudio completionHandler:^(BOOL granted) {
        allowed=granted;
        dispatch_semaphore_signal(done);
    }];
    while (!submit) {
        if (!dispatch_semaphore_wait(done,dispatch_time(DISPATCH_TIME_NOW,25*NSEC_PER_MSEC)))
            return allowed;
    }
    return false;
}

struct Clip {
    std::vector<float> pcm;
    std::atomic_uint frames{0};
    explicit Clip(unsigned capacity):pcm(capacity) {}
};

// Inspect only complete, already published 20 ms windows on the control
// thread. A short click must not count as a reply. Keep the entire clip,
// including soft initial consonants, for Vosk.
struct CafePause {
    unsigned cursor=0, voiced=0, quiet=0;
    float floor=0;
    bool ended(const Clip &clip, unsigned window) {
        const unsigned count=clip.frames.load(std::memory_order_acquire);
        while (cursor+window<=count) {
            float energy=0;
            for (unsigned i=0;i<window;++i) {
                float sample=clip.pcm[cursor++];
                energy+=sample*sample;
            }
            float rms=std::sqrt(energy/window);
            if (cursor==window) floor=rms;
            if (rms>std::max(.0035f,floor*2.4f)) {
                ++voiced;
                quiet=0;
            } else if (++quiet>=45 && voiced>=5) {
                return true;
            } else if (quiet>=5 && voiced<5) {
                voiced=0;
            }
            floor+=(rms-floor)*(rms<floor ? .25f : .02f);
        }
        return false;
    }
};

static NSString *listen(bool cafe=false) {
    // The café permission dialog belongs to --prepare, before Mia speaks.
    bool allowed=cafe ? [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeAudio]==AVAuthorizationStatusAuthorized
                      : permissionGranted();
    if (!allowed) return submit ? @"empty" : @"denied";
    if (submit) return @"empty";
    AVAudioEngine *engine=[AVAudioEngine new];
    AVAudioInputNode *input=engine.inputNode;
    AVAudioFormat *format=[input outputFormatForBus:0];
    const double rate=format.sampleRate;
    if (!input || !format.channelCount || !std::isfinite(rate) || rate<8000 || rate>384000 ||
        format.commonFormat!=AVAudioPCMFormatFloat32) return @"error";
    auto clip=std::make_shared<Clip>((unsigned)(rate*kSeconds));
    [input installTapOnBus:0 bufferSize:1024 format:format
         block:^(AVAudioPCMBuffer *buffer,AVAudioTime *) {
        if (submit || !buffer.floatChannelData) return;
        unsigned pos=clip->frames.load(std::memory_order_relaxed);
        unsigned n=std::min<unsigned>(buffer.frameLength,(unsigned)clip->pcm.size()-pos);
        const float *src=buffer.floatChannelData[0];
        const unsigned stride=(unsigned)buffer.stride;
        for (unsigned i=0;i<n;++i) clip->pcm[pos+i]=src[i*stride];
        clip->frames.store(pos+n,std::memory_order_release);
    }];
    NSError *error=nil;
    bool started=false;
    @try {
        [engine prepare];
        started=!submit && [engine startAndReturnError:&error];
        const double deadline=NSProcessInfo.processInfo.systemUptime+kSeconds;
        CafePause pause;
        while (started && !submit && engine.running &&
               clip->frames.load(std::memory_order_acquire)<clip->pcm.size() &&
               NSProcessInfo.processInfo.systemUptime<deadline) {
            if (cafe && pause.ended(*clip,(unsigned)std::lround(rate*.02))) break;
            [NSThread sleepForTimeInterval:.02];
        }
    } @finally {
        [engine stop];
        [input removeTapOnBus:0];
    }
    if (!started || error) return submit ? @"empty" : @"error";
    return recognize(clip->pcm.data(),clip->frames.load(std::memory_order_acquire),rate);
}

int main(int argc,const char **argv) {
    std::signal(SIGUSR1,finish);
    std::signal(SIGTERM,SIG_DFL);
    @autoreleasepool {
        NSString *answer=@"error";
        @try {
            try {
                if (argc==3 && !strcmp(argv[1],"--sample")) answer=sample(argv[2]);
                else if (argc==2 && !strcmp(argv[1],"--prepare"))
                    answer=permissionGranted() ? @"ready" : @"denied";
                else if (argc==2 && !strcmp(argv[1],"--cafe")) answer=listen(true);
                else if (argc==1) answer=listen();
            } catch (...) { answer=@"error"; }
        } @catch (NSException *) { answer=@"error"; }
        puts(answer.UTF8String);
        fflush(stdout);
    }
    return 0;
}
