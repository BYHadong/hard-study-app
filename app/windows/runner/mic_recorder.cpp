#include "mic_recorder.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <fstream>
#include <vector>

namespace {

float ClampFloat(float v, float lo, float hi) {
  return std::max(lo, std::min(hi, v));
}

void WriteLe16(std::ofstream& out, uint16_t v) {
  char b[2] = {static_cast<char>(v & 0xFF),
               static_cast<char>((v >> 8) & 0xFF)};
  out.write(b, 2);
}

void WriteLe32(std::ofstream& out, uint32_t v) {
  char b[4] = {
      static_cast<char>(v & 0xFF),
      static_cast<char>((v >> 8) & 0xFF),
      static_cast<char>((v >> 16) & 0xFF),
      static_cast<char>((v >> 24) & 0xFF),
  };
  out.write(b, 4);
}

}  // namespace

MicRecorder::MicRecorder() = default;

MicRecorder::~MicRecorder() {
  Stop();
}

// static
int MicRecorder::GetDeviceCount() {
  return static_cast<int>(::waveInGetNumDevs());
}

bool MicRecorder::Start(const std::wstring& output_wav_path, int max_seconds,
                        double silence_timeout_sec,
                        double no_speech_timeout_sec, int* out_error_code) {
  Stop();

  if (GetDeviceCount() <= 0) {
    if (out_error_code != nullptr) {
      *out_error_code = MMSYSERR_NODRIVER;
    }
    return false;
  }

  wave_event_ = ::CreateEventW(nullptr, FALSE, FALSE, nullptr);
  if (wave_event_ == nullptr) {
    if (out_error_code != nullptr) {
      *out_error_code = MMSYSERR_ERROR;
    }
    return false;
  }

  WAVEFORMATEX wfx = {};
  wfx.wFormatTag = WAVE_FORMAT_PCM;
  wfx.nChannels = 1;
  wfx.nSamplesPerSec = kSampleRate;
  wfx.wBitsPerSample = 16;
  wfx.nBlockAlign = static_cast<WORD>(wfx.nChannels * (wfx.wBitsPerSample / 8));
  wfx.nAvgBytesPerSec = wfx.nSamplesPerSec * wfx.nBlockAlign;

  MMRESULT rc = ::waveInOpen(
      &hwave_in_, WAVE_MAPPER, &wfx,
      reinterpret_cast<DWORD_PTR>(wave_event_), 0, CALLBACK_EVENT);
  if (rc != MMSYSERR_NOERROR) {
    ::CloseHandle(wave_event_);
    wave_event_ = nullptr;
    hwave_in_ = nullptr;
    if (out_error_code != nullptr) {
      *out_error_code = static_cast<int>(rc);
    }
    return false;
  }

  for (size_t i = 0; i < kNumBuffers; ++i) {
    buffers_[i].assign(kSamplesPerBuffer, 0);
    headers_[i] = {};
    headers_[i].lpData = reinterpret_cast<LPSTR>(buffers_[i].data());
    headers_[i].dwBufferLength =
        static_cast<DWORD>(kSamplesPerBuffer * sizeof(int16_t));
    ::waveInPrepareHeader(hwave_in_, &headers_[i], sizeof(WAVEHDR));
    ::waveInAddBuffer(hwave_in_, &headers_[i], sizeof(WAVEHDR));
  }

  {
    std::lock_guard<std::mutex> lock(mu_);
    output_wav_path_ = output_wav_path;
    session_samples_.clear();
    session_samples_.reserve(static_cast<size_t>(max_seconds) * kSampleRate);
    max_seconds_ = std::max(3, std::min(30, max_seconds));
    silence_timeout_sec_ = std::max(0.8, std::min(8.0, silence_timeout_sec));
    no_speech_timeout_sec_ = std::max(2.0, std::min(15.0, no_speech_timeout_sec));
    total_sec_ = 0.0;
    speech_accum_sec_ = 0.0;
    silence_sec_ = 0.0;
    speech_detected_ = false;
    noise_hp_rms_ = 0.002f;
    noise_raw_rms_ = 0.006f;
    live_level_ = 0.0;
    completed_ = false;
    stop_reason_.clear();
    mic_level_ = 0.0;
    low_volume_warning_ = false;
    finalized_wav_path_.clear();
  }

  stop_requested_.store(false);
  recording_.store(true);

  rc = ::waveInStart(hwave_in_);
  if (rc != MMSYSERR_NOERROR) {
    recording_.store(false);
    CloseWaveIn();
    if (out_error_code != nullptr) {
      *out_error_code = static_cast<int>(rc);
    }
    return false;
  }

  worker_ = std::thread(&MicRecorder::WorkerLoop, this);
  if (out_error_code != nullptr) {
    *out_error_code = 0;
  }
  return true;
}

void MicRecorder::WorkerLoop() {
  std::string auto_stop_reason;

  while (!stop_requested_.load()) {
    ::WaitForSingleObject(wave_event_, 100);
    if (stop_requested_.load()) {
      break;
    }

    for (size_t i = 0; i < kNumBuffers; ++i) {
      if ((headers_[i].dwFlags & WHDR_DONE) == 0) {
        continue;
      }
      const size_t sample_count =
          headers_[i].dwBytesRecorded / sizeof(int16_t);
      if (sample_count > 0) {
        ProcessChunk(buffers_[i].data(), sample_count);
      }

      {
        std::lock_guard<std::mutex> lock(mu_);
        if (speech_detected_ && silence_sec_ >= silence_timeout_sec_) {
          auto_stop_reason = "silence_timeout";
        } else if (!speech_detected_ && total_sec_ >= no_speech_timeout_sec_) {
          auto_stop_reason = "no_speech_timeout";
        } else if (total_sec_ >= static_cast<double>(max_seconds_)) {
          auto_stop_reason = "max_duration";
        }
      }

      if (!auto_stop_reason.empty()) {
        break;
      }

      headers_[i].dwBytesRecorded = 0;
      ::waveInAddBuffer(hwave_in_, &headers_[i], sizeof(WAVEHDR));
    }

    if (!auto_stop_reason.empty()) {
      break;
    }
  }

  // Drain any remaining filled samples if manually stopped.
  if (auto_stop_reason.empty()) {
    for (size_t i = 0; i < kNumBuffers; ++i) {
      if ((headers_[i].dwFlags & WHDR_DONE) != 0 &&
          headers_[i].dwBytesRecorded >= sizeof(int16_t)) {
        ProcessChunk(buffers_[i].data(),
                     headers_[i].dwBytesRecorded / sizeof(int16_t));
      }
    }
    auto_stop_reason = "manual_stop";
  }

  CloseWaveIn();

  {
    std::lock_guard<std::mutex> lock(mu_);
    FinalizeRecordingLocked(auto_stop_reason);
  }
  recording_.store(false);
}

void MicRecorder::ProcessChunk(const int16_t* pcm, size_t count) {
  if (count == 0) {
    return;
  }

  double sum = 0.0;
  std::vector<float> f(count);
  for (size_t i = 0; i < count; ++i) {
    const float v = static_cast<float>(pcm[i]) / 32768.0f;
    f[i] = v;
    sum += static_cast<double>(v);
  }
  const float mean = static_cast<float>(sum / static_cast<double>(count));

  double raw_sq = 0.0;
  double hp_sq = 0.0;
  float prev = 0.0f;
  for (size_t i = 0; i < count; ++i) {
    const float z = f[i] - mean;
    raw_sq += static_cast<double>(z * z);
    if (i > 0) {
      const float d = z - prev;
      hp_sq += static_cast<double>(d * d);
    }
    prev = z;
  }

  const float raw_rms = static_cast<float>(std::sqrt(raw_sq / static_cast<double>(count)));
  const float hp_rms =
      count > 1 ? static_cast<float>(std::sqrt(hp_sq / static_cast<double>(count - 1)))
                : raw_rms;
  const double chunk_sec = static_cast<double>(count) / static_cast<double>(kSampleRate);

  std::lock_guard<std::mutex> lock(mu_);
  session_samples_.insert(session_samples_.end(), f.begin(), f.end());
  total_sec_ += chunk_sec;
  live_level_ = static_cast<double>(ClampFloat(raw_rms * 8.0f, 0.0f, 1.0f));

  const float hp_thresh = std::max(0.0035f, noise_hp_rms_ * 2.6f);
  const float raw_thresh = std::max(0.012f, noise_raw_rms_ * 2.8f);
  const bool is_speech = (hp_rms > hp_thresh) || (raw_rms > raw_thresh);

  if (is_speech) {
    speech_accum_sec_ += chunk_sec;
    silence_sec_ = 0.0;
    if (!speech_detected_ && speech_accum_sec_ >= 0.12) {
      speech_detected_ = true;
    }
  } else {
    if (speech_detected_) {
      silence_sec_ += chunk_sec;
    } else {
      const float c_hp = ClampFloat(hp_rms, 0.0008f, 0.020f);
      const float c_raw = ClampFloat(raw_rms, 0.002f, 0.035f);
      noise_hp_rms_ = noise_hp_rms_ * 0.85f + c_hp * 0.15f;
      noise_raw_rms_ = noise_raw_rms_ * 0.85f + c_raw * 0.15f;
    }
  }
}

void MicRecorder::FinalizeRecordingLocked(const std::string& reason) {
  if (completed_) {
    return;
  }
  completed_ = true;
  stop_reason_ = reason;

  float peak = 0.0f;
  bool low_vol = true;
  if (!session_samples_.empty() && !output_wav_path_.empty()) {
    if (WriteProcessedWav(output_wav_path_, session_samples_, &peak, &low_vol)) {
      finalized_wav_path_ = output_wav_path_;
    }
  }
  mic_level_ = static_cast<double>(peak);
  low_volume_warning_ = low_vol;
}

bool MicRecorder::WriteProcessedWav(const std::wstring& path,
                                    const std::vector<float>& raw_samples,
                                    float* out_peak, bool* out_low_vol) {
  const size_t n = raw_samples.size();
  if (n == 0) {
    *out_peak = 0.0f;
    *out_low_vol = true;
    return false;
  }

  // DC removal
  double sum = 0.0;
  for (size_t i = 0; i < n; ++i) {
    sum += static_cast<double>(raw_samples[i]);
  }
  const float mean = static_cast<float>(sum / static_cast<double>(n));

  // 1st-order high-pass filter: y[n] = x[n] - x[n-1] + 0.96 * y[n-1]
  std::vector<float> filtered(n);
  std::vector<float> abs_vals(n);
  float prev_x = 0.0f;
  float prev_y = 0.0f;
  for (size_t i = 0; i < n; ++i) {
    const float x = raw_samples[i] - mean;
    const float y = (x - prev_x) + 0.96f * prev_y;
    filtered[i] = y;
    abs_vals[i] = std::fabs(y);
    prev_x = x;
    prev_y = y;
  }

  // 98th percentile peak for robust AGC
  const size_t pct_idx = static_cast<size_t>(static_cast<double>(n - 1) * 0.98);
  std::nth_element(abs_vals.begin(), abs_vals.begin() + pct_idx,
                   abs_vals.end());
  const float peak = abs_vals[pct_idx];
  *out_peak = peak;
  *out_low_vol = peak < 0.035f;

  float gain = 1.0f;
  if (peak >= 0.004f && peak < 0.75f) {
    gain = std::min(16.0f, 0.85f / peak);
  }

  std::ofstream out(path, std::ios::binary | std::ios::trunc);
  if (!out.is_open()) {
    return false;
  }

  const uint32_t data_bytes = static_cast<uint32_t>(n * sizeof(int16_t));
  out.write("RIFF", 4);
  WriteLe32(out, 36 + data_bytes);
  out.write("WAVE", 4);
  out.write("fmt ", 4);
  WriteLe32(out, 16);             // PCM chunk size
  WriteLe16(out, 1);              // PCM format
  WriteLe16(out, 1);              // mono
  WriteLe32(out, kSampleRate);    // 16000 Hz
  WriteLe32(out, kSampleRate * 2);
  WriteLe16(out, 2);              // block align
  WriteLe16(out, 16);             // bits per sample
  out.write("data", 4);
  WriteLe32(out, data_bytes);

  std::vector<int16_t> pcm_out(n);
  for (size_t i = 0; i < n; ++i) {
    const float s = ClampFloat(filtered[i] * gain, -1.0f, 1.0f);
    pcm_out[i] = static_cast<int16_t>(s * 32767.0f);
  }
  out.write(reinterpret_cast<const char*>(pcm_out.data()),
            static_cast<std::streamsize>(data_bytes));
  out.flush();
  return out.good();
}

void MicRecorder::CloseWaveIn() {
  if (hwave_in_ != nullptr) {
    ::waveInStop(hwave_in_);
    ::waveInReset(hwave_in_);
    for (size_t i = 0; i < kNumBuffers; ++i) {
      if ((headers_[i].dwFlags & WHDR_PREPARED) != 0) {
        ::waveInUnprepareHeader(hwave_in_, &headers_[i], sizeof(WAVEHDR));
      }
    }
    ::waveInClose(hwave_in_);
    hwave_in_ = nullptr;
  }
  if (wave_event_ != nullptr) {
    ::CloseHandle(wave_event_);
    wave_event_ = nullptr;
  }
}

MicPollStatus MicRecorder::Poll() {
  std::lock_guard<std::mutex> lock(mu_);
  MicPollStatus st;
  st.recording = recording_.load();
  st.completed = completed_;
  st.speech_detected = speech_detected_;
  st.silence_elapsed_sec = silence_sec_;
  st.live_level = live_level_;
  st.mic_level = mic_level_;
  st.low_volume_warning = low_volume_warning_;
  st.stop_reason = stop_reason_;
  st.wav_path = finalized_wav_path_;
  return st;
}

MicPollStatus MicRecorder::Stop() {
  if (worker_.joinable()) {
    stop_requested_.store(true);
    if (wave_event_ != nullptr) {
      ::SetEvent(wave_event_);
    }
    worker_.join();
  } else {
    CloseWaveIn();
    recording_.store(false);
  }
  return Poll();
}
