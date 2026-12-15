#include "contact_camera.h"

#include <windows.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Graphics.Imaging.h>
#include <winrt/Windows.Media.Capture.Frames.h>
#include <winrt/Windows.Media.Capture.h>
#include <winrt/Windows.Media.MediaProperties.h>
#include <winrt/Windows.Media.h>
#include <winrt/Windows.Storage.Streams.h>

#include <algorithm>
#include <memory>
#include <vector>

namespace {
using namespace winrt::Windows::Graphics::Imaging;
using namespace winrt::Windows::Media::Capture;
using namespace winrt::Windows::Media::Capture::Frames;
using namespace winrt::Windows::Storage::Streams;
using winrt::Windows::Media::MediaProperties::MediaEncodingSubtypes;
using Value = flutter::EncodableValue;
using Reply = std::unique_ptr<flutter::MethodResult<Value>>;

// All session state and Flutter replies belong to the window's STA. The reader
// keeps only the newest frame. Never take a photo or create a file on disk.
struct Camera {
  MediaCapture device{nullptr};
  MediaFrameReader reader{nullptr};
  bool stopped = false;

  void Stop() {
    stopped = true;
    reader = nullptr;
    if (device) {
      try {
        device.Close();
      } catch (const winrt::hresult_error&) {
        // The camera may already have been unplugged.
      }
      device = nullptr;
    }
  }
  ~Camera() { Stop(); }
};

winrt::fire_and_forget Start(std::shared_ptr<Camera> camera, Reply reply) {
  try {
    MediaCaptureInitializationSettings settings;
    settings.StreamingCaptureMode(StreamingCaptureMode::Video);
    settings.MemoryPreference(MediaCaptureMemoryPreference::Cpu);
    settings.SharingMode(MediaCaptureSharingMode::SharedReadOnly);
    auto device = MediaCapture();
    co_await device.InitializeAsync(settings);
    if (camera->stopped) co_return reply->Error("cancelled");
    camera->device = device;
    MediaFrameSource source{nullptr};
    for (const auto& entry : device.FrameSources()) {
      auto candidate = entry.Value();
      if (candidate.Info().SourceKind() == MediaFrameSourceKind::Color) {
        source = candidate;
        if (source.Info().MediaStreamType() == MediaStreamType::VideoPreview) break;
      }
    }
    if (!source) {
      camera->Stop();
      co_return reply->Error("camera");
    }
    const auto current = source.CurrentFormat();
    if (!current || !current.VideoFormat()) {
      camera->Stop();
      co_return reply->Error("camera");
    }
    const auto format = current.VideoFormat();
    const auto width = format.Width();
    const auto height = format.Height();
    const double scale = std::min(1.0, 1280.0 / std::max(width, height));
    BitmapSize size{static_cast<uint32_t>(width * scale) & ~1u,
                    static_cast<uint32_t>(height * scale) & ~1u};
    auto reader = co_await device.CreateFrameReaderAsync(
        source, MediaEncodingSubtypes::Bgra8(), size);
    if (camera->stopped) co_return reply->Error("cancelled");
    reader.AcquisitionMode(MediaFrameReaderAcquisitionMode::Realtime);
    auto status = co_await reader.StartAsync();
    if (camera->stopped) co_return reply->Error("cancelled");
    if (status != MediaFrameReaderStartStatus::Success) {
      camera->Stop();
      co_return reply->Error("camera");
    }
    camera->reader = reader;
    reply->Success();
  } catch (const winrt::hresult_error& e) {
    camera->Stop();
    reply->Error(e.code() == E_ACCESSDENIED ? "permission" : "camera");
  } catch (...) {
    camera->Stop();
    reply->Error("camera");
  }
}

winrt::fire_and_forget Frame(std::shared_ptr<Camera> camera, Reply reply) {
  try {
    if (!camera->reader) co_return reply->Error("camera");
    auto frame = camera->reader.TryAcquireLatestFrame();
    if (!frame) co_return reply->Success();
    auto video = frame.VideoMediaFrame();
    if (!video) co_return reply->Success();
    auto pixels = video.SoftwareBitmap();
    if (!pixels) co_return reply->Error("camera");
    InMemoryRandomAccessStream stream;
    auto encoder = co_await BitmapEncoder::CreateAsync(
        BitmapEncoder::JpegEncoderId(), stream);
    encoder.SetSoftwareBitmap(pixels);
    co_await encoder.FlushAsync();
    if (camera->stopped) co_return reply->Success();
    auto length = static_cast<uint32_t>(stream.Size());
    DataReader data(stream.GetInputStreamAt(0));
    co_await data.LoadAsync(length);
    std::vector<uint8_t> bytes(length);
    data.ReadBytes(bytes);
    if (camera->stopped) co_return reply->Success();
    reply->Success(Value(std::move(bytes)));
  } catch (...) {
    reply->Error("camera");
  }
}
}  // namespace

void RegisterContactCamera(flutter::BinaryMessenger* messenger) {
  flutter::MethodChannel<Value> channel(
      messenger, "airim/contact_camera", &flutter::StandardMethodCodec::GetInstance());
  channel.SetMethodCallHandler(
      [camera = std::shared_ptr<Camera>()](const flutter::MethodCall<Value>& call,
                                          Reply result) mutable {
        if (call.method_name() == "start") {
          if (camera) camera->Stop();
          camera = std::make_shared<Camera>();
          Start(camera, std::move(result));
        } else if (call.method_name() == "frame") {
          if (!camera) return result->Error("camera");
          Frame(camera, std::move(result));
        } else if (call.method_name() == "stop") {
          if (camera) camera->Stop();
          camera.reset();
          result->Success();
        } else {
          result->NotImplemented();
        }
      });
}
