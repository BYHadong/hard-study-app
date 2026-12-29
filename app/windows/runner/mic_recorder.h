#ifndef RUNNER_MIC_RECORDER_H_
#define RUNNER_MIC_RECORDER_H_

#include <windows.h>
#include <mmsystem.h>

#include <atomic>
#include <cstdint>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

struct MicPollStatus {
  bool recording = false;
  bool completed = false;
  bool speech_detected = false;
  double silence_elapsed_sec = 0.0;
  double live_level = 0.0;
  double mic_level = 0.0;
  bool low_volume_warning = false;
  std::string stop_reason;
  std::wstring wav_path;
};

// Native Win32 waveIn PCM 16kHz mono microphone recorder with adaptive
// high-pass silence endpoint detection (2.0s post-speech silence auto-stop)
// and AGC post-processing to a standard 44-byte RIFF PCM WAV file.
class MicRecorder {
 public:
  MicRecorder();
  ~MicRecorder();

  MicRecorder(const MicRecorder&) = delete;
  MicRecorder& operator=(const MicRecorder&) = delete;

  static int GetDeviceCount();

  bool Start(const std::wstring& output_wav_path, int max_seconds,
             double silence_timeout_sec, double no_speech_timeout_sec,
             int* out_error_code = nullptr);
  MicPollStatus Poll();
  MicPollStatus Stop();

 private:
  void WorkerLoop();
  void ProcessChunk(const int16_t* pcm, size_t count);
  void FinalizeRecordingLocked(const std::string& reason);
  bool WriteProcessedWav(const std::wstring& path,
                         const std::vector<float>& raw_samples,
                         float* out_peak, bool* out_low_vol);
  void CloseWaveIn();

  std::mutex mu_;
  HWAVEIN hwave_in_ = nullptr;
  HANDLE wave_event_ = nullptr;
  std::thread worker_;
  std::atomic<bool> stop_requested_{false};
  std::atomic<bool> recording_{false};

  static constexpr size_t kNumBuffers = 8;
  static constexpr size_t kSamplesPerBuffer = 1600;  // 100ms @ 16kHz
  static constexpr uint32_t kSampleRate = 16000;

  std::vector<int16_t> buffers_[kNumBuffers];
  WAVEHDR headers_[kNumBuffers] = {};

  // Session state (guarded by mu_)
  std::wstring output_wav_path_;
  std::vector<float> session_samples_;
  int max_seconds_ = 15;
  double silence_timeout_sec_ = 2.0;
  double no_speech_timeout_sec_ = 6.0;

  // SilenceEndpointTracker state (guarded by mu_)
  double total_sec_ = 0.0;
  double speech_accum_sec_ = 0.0;
  double silence_sec_ = 0.0;
  bool speech_detected_ = false;
  float noise_hp_rms_ = 0.002f;
  float noise_raw_rms_ = 0.006f;
  double live_level_ = 0.0;

  // Finalized status (guarded by mu_)
  bool completed_ = false;
  std::string stop_reason_;
  double mic_level_ = 0.0;
  bool low_volume_warning_ = false;
  std::wstring finalized_wav_path_;
};

#endif  // RUNNER_MIC_RECORDER_H_
