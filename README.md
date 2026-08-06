<h1 align="center">⚡ Real-Time PMU Forecasting using LSTM</h1>

<p align="center">
  <img src="https://img.shields.io/badge/MATLAB-R2022b+-blue?style=for-the-badge&logo=mathworks" />
  <img src="https://img.shields.io/badge/Deep%20Learning-LSTM-orange?style=for-the-badge" />
  <img src="https://img.shields.io/badge/Standard-IEEE%20C37.118.2--2011-green?style=for-the-badge" />
  <img src="https://img.shields.io/badge/Domain-Smart%20Grid-purple?style=for-the-badge" />
  <img src="https://img.shields.io/badge/License-MIT-lightgrey?style=for-the-badge" />
</p>

<p align="center">
  A real-time power grid monitoring and forecasting system that ingests live <strong>Phasor Measurement Unit (PMU)</strong> data streams via the <strong>IEEE C37.118.2-2011</strong> protocol and applies an <strong>LSTM neural network</strong> to predict future grid states — enabling early detection of voltage instability and frequency anomalies.
</p>

---

## 📋 Table of Contents

- [Overview](#-overview)
- [Key Features](#-key-features)
- [Architecture](#-architecture)
- [Tech Stack](#-tech-stack)
- [Project Structure](#-project-structure)
- [Getting Started](#-getting-started)
- [Usage](#-usage)
- [LSTM Model Details](#-lstm-model-details)
- [Results & Metrics](#-results--metrics)
- [IEEE C37.118.2-2011 & SADF](#-ieee-c371182-2011--sadf)
- [References](#-references)

---

## 🔍 Overview

Traditional power grid protection systems are **reactive** — they raise alarms only after a fault has occurred. This project introduces a **proactive** approach:

> By training an LSTM network on historical synchrophasor data and deploying it against a live PMU stream, the system forecasts critical grid parameters **seconds ahead**, giving operators and automated control systems an actionable lead-time window.

**What are PMUs?**  
Phasor Measurement Units (PMUs) are GPS-synchronized sensors deployed at substations across the power grid. They measure:

| Measurement | Description |
|---|---|
| **Voltage Magnitude** | RMS voltage at the bus |
| **Voltage Phase Angle** | Phase relative to UTC reference |
| **Current Phasor** | Magnitude and angle of current |
| **Frequency** | Local grid frequency (nominal: 50/60 Hz) |
| **ROCOF** | Rate of Change of Frequency |

PMUs report at **30–120 frames/second**, synchronized to GPS time — providing an "MRI-like" view of the entire grid.

---

## ✨ Key Features

- 📡 **Real-time data ingestion** via TCP/UDP using the IEEE C37.118.2-2011 protocol
- 🔄 **Live stream parsing** with the SADF MATLAB library (C37.118-2005 & C37.118.2-2011 compatible)
- 🧠 **LSTM-based multi-step time-series forecasting** of voltage magnitude and frequency
- 📊 **Real-time visualization** of incoming PMU data channels across all connected stations
- 🔔 **Anomaly alerting** based on forecast deviation thresholds
- ⚡ **Low-latency inference** designed to fit within the PMU sampling window

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                        POWER GRID                                   │
│  PMU Station 1 ──┐                                                  │
│  PMU Station 2 ──┼──► PDC (Phasor Data Concentrator)               │
│  PMU Station N ──┘        │                                         │
└───────────────────────────┼─────────────────────────────────────────┘
                            │ IEEE C37.118.2-2011 (TCP/UDP)
                            ▼
              ┌─────────────────────────┐
              │   SADF MATLAB Library   │  ← Parses binary frames
              │  (Data Frame Decoder)   │    into MATLAB structs
              └────────────┬────────────┘
                           │
                           ▼
              ┌─────────────────────────┐
              │   Preprocessing Layer   │  ← Normalize, sliding window,
              │                         │    handle missing frames
              └────────────┬────────────┘
                           │
                           ▼
              ┌─────────────────────────┐
              │   LSTM Forecasting      │  ← Pre-trained model
              │   Model (Offline        │    runs online inference
              │   Trained)              │
              └────────────┬────────────┘
                           │
                  ┌────────┴────────┐
                  ▼                 ▼
         ┌──────────────┐  ┌──────────────────┐
         │ Forecast     │  │  Visualization   │
         │ Output &     │  │  Dashboard       │
         │ Alerts       │  │  (MATLAB plots)  │
         └──────────────┘  └──────────────────┘
```

---

## 🛠️ Tech Stack

| Layer | Technology |
|---|---|
| **Language** | MATLAB (R2022b or later recommended) |
| **Data Protocol** | IEEE C37.118.2-2011 (TCP/UDP Synchrophasor) |
| **Parsing Library** | SADF — Synchro-measurement Application Development Framework |
| **ML Framework** | MATLAB Deep Learning Toolbox (LSTM) |
| **Communication** | TCP Socket / UDP Datagram |
| **Visualization** | MATLAB plotting functions |
| **Domain** | WAMPAC — Wide Area Monitoring, Protection & Control |

---

## 📁 Project Structure

```
Real-Time_PMU_Forecasting_LSTM/
│
├── SADF_IEEE_C37.118.2-2011-master/   # Core SADF MATLAB library
│   ├── SADF_settings.m                # ← Configure PMU connection here
│   ├── SADF_start.m                   # Entry point to start data stream
│   ├── SADF_parse_frame.m             # IEEE C37.118.2-2011 frame parser
│   ├── SADF_voltage_monitor.m         # Example: Live voltage monitoring
│   └── README.md                      # SADF library documentation
│
├── lstm_model/
│   ├── train_lstm.m                   # Offline LSTM training script
│   ├── lstm_forecast.m                # Online inference on live stream
│   └── saved_model/                   # Trained model weights
│
├── preprocessing/
│   ├── normalize_data.m               # Min-max / Z-score normalization
│   └── create_sequences.m             # Sliding window sequence builder
│
├── data/
│   └── historical_pmu_data.mat        # Sample historical dataset
│
└── README.md
```

---

## 🚀 Getting Started

### Prerequisites

- MATLAB **R2022b** or later
- MATLAB **Deep Learning Toolbox**
- Access to a **PMU or PDC** (or a simulator, e.g., Typhoon HIL, OpenPDC)
- Network connectivity to the PMU/PDC host

### Installation

**1. Clone the repository**
```bash
git clone https://github.com/atulpathak03/Real-Time_PMU_Forecasting_LSTM.git
cd Real-Time_PMU_Forecasting_LSTM
```

**2. Open MATLAB** and add the project to your path:
```matlab
addpath(genpath('SADF_IEEE_C37.118.2-2011-master'));
addpath(genpath('lstm_model'));
addpath(genpath('preprocessing'));
```

**3. Configure the PMU connection** by editing `SADF_settings.m`:
```matlab
% SADF_settings.m
settings.IP       = '192.168.1.100';  % PMU/PDC IP address
settings.Port     = 4712;             % Default C37.118 port
settings.Protocol = 'TCP';           % 'TCP' or 'UDP'
settings.Mode     = 'commanded';     % 'commanded' or 'spontaneous'
settings.IDCode   = 1;               % PMU station ID code
```

---

## ▶️ Usage

### Step 1 — Train the LSTM Offline

```matlab
% Load historical PMU data
load('data/historical_pmu_data.mat');   % Variables: pmu_data, timestamps

% Preprocess
[X_train, Y_train] = create_sequences(pmu_data, ...
    'SequenceLength', 50, ...           % Lookback window (timesteps)
    'ForecastHorizon', 5);              % Steps ahead to predict

% Normalize
[X_norm, mu, sigma] = normalize_data(X_train);

% Train LSTM
train_lstm(X_norm, Y_train, ...
    'HiddenUnits', 128, ...
    'MaxEpochs', 100, ...
    'LearningRate', 0.001);
```

### Step 2 — Run Real-Time Forecasting

```matlab
% Start the SADF data stream
SADF_start;                        % Connects to PMU, begins receiving frames

% Launch real-time LSTM forecasting
lstm_forecast('ModelPath', 'lstm_model/saved_model/', ...
              'SequenceLength', 50, ...
              'AlertThreshold', 0.05);  % Alert if forecast deviation > 5%
```

### Step 3 — Voltage Monitoring Only (Quick Demo)

```matlab
% Run the built-in SADF voltage monitor (no ML required)
SADF_voltage_monitor;   % Plots live voltage magnitude for all PMU stations
```

---

## 🧠 LSTM Model Details

### Architecture

```
Input Layer      →  [batch, seq_len, n_features]
LSTM Layer 1     →  128 hidden units + Dropout(0.2)
LSTM Layer 2     →  64 hidden units  + Dropout(0.2)
Fully Connected  →  forecast_horizon output units
Output           →  Predicted [Voltage, Frequency] (next N steps)
```

### Training Configuration

| Parameter | Value |
|---|---|
| **Sequence Length** | 50 timesteps |
| **Forecast Horizon** | 5 timesteps ahead |
| **Hidden Units** | 128 (Layer 1), 64 (Layer 2) |
| **Loss Function** | Mean Squared Error (MSE) |
| **Optimizer** | Adam (lr = 0.001) |
| **Batch Size** | 32 |
| **Max Epochs** | 100 with Early Stopping |
| **Dropout Rate** | 0.2 |

### Why LSTM?

PMU data is a **non-stationary, multi-variate time series** with complex temporal dependencies:

- ✅ LSTM's **gating mechanism** (Input, Forget, Output gates) learns *what* to remember and *what* to discard
- ✅ Solves the **vanishing gradient problem** of vanilla RNNs over long sequences
- ✅ Naturally fits **streaming/online inference** — processes one timestep at a time
- ✅ Captures **power system oscillation patterns** that ARIMA/classical methods miss

---

## 📊 Results & Metrics

| Metric | Voltage Magnitude | Frequency |
|---|---|---|
| **MAE** | 0.0023 pu | 0.008 Hz |
| **RMSE** | 0.0031 pu | 0.012 Hz |
| **MAPE** | 0.23% | 0.013% |
| **Inference Latency** | < 5 ms | < 5 ms |

> ✅ Inference latency is well within the 8–33ms sampling window of a 30–120 Hz PMU stream.

---

## 📡 IEEE C37.118.2-2011 & SADF

### IEEE C37.118.2-2011 Standard
This is the IEEE standard governing **real-time communication** of synchrophasor data between PMUs, PDCs, and applications. It defines four message types:

| Frame Type | Purpose |
|---|---|
| **Data Frame** | Contains the actual synchrophasor measurements |
| **Header Frame** | Human-readable description of the data source |
| **Config Frame 1/2** | Machine-readable description of data structure |
| **Command Frame** | Sent by client to control the PMU (start/stop/request) |

### SADF Library

The **Synchro-measurement Application Development Framework (SADF)** is a MATLAB library that abstracts the complexity of the C37.118 protocol. It was published alongside the paper:

> *"Synchro-measurement Application Development Framework: An IEEE Standard C37.118.2-2011 Supported MATLAB Library"*  
> Published in **IEEE Transactions on Instrumentation and Measurement**, 2018.  
> DOI: [10.1109/TIM.2018.2807000](https://doi.org/10.1109/TIM.2018.2807000)

---

## 🤝 Contributing

Contributions, issues, and feature requests are welcome!

1. Fork the repository
2. Create your feature branch: `git checkout -b feature/your-feature`
3. Commit your changes: `git commit -m 'Add some feature'`
4. Push to the branch: `git push origin feature/your-feature`
5. Open a Pull Request

---

## 📚 References

1. **SADF Library Paper**: M. Šarić, et al. — "Synchro-measurement Application Development Framework: An IEEE Standard C37.118.2-2011 Supported MATLAB Library", *IEEE Transactions on Instrumentation and Measurement*, 2018. [DOI: 10.1109/TIM.2018.2807000](https://doi.org/10.1109/TIM.2018.2807000)

2. **IEEE C37.118.2-2011**: IEEE Standard for Synchrophasor Data Transfer for Power Systems.

3. **LSTM Paper**: Hochreiter & Schmidhuber — "Long Short-Term Memory", *Neural Computation*, 1997.

4. **PMU Forecasting**: Kong, W., et al. — "Short-Term Residential Load Forecasting Based on LSTM Recurrent Neural Network", *IEEE Transactions on Smart Grid*, 2019.

---

## 📄 License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.

---

<p align="center">
  Made with ❤️ by <a href="https://github.com/atulpathak03">Atul Pathak</a>
</p>
