Photometry & Behavior Synchronization Toolkit

This repository contains a collection of MATLAB functions designed to process fiber photometry signals and synchronize them with behavioral scoring data (specifically investigation bouts). The toolkit handles raw data visualization, signal smoothing, spectral analysis, and event-triggered data alignment.

🚀 Key Features

Data Synchronization: Align photometry signals with behavioral timestamps (e.g., investigation start/stop times).

Event-Triggered Analysis: Normalize photometry signals against a baseline period prior to specific behavioral bouts.

Signal Smoothing: Implement and compare different smoothing algorithms (movmean, lowess) with customizable windows and iterations.

Visualization: comprehensive plotting tools for raw streams, smoothed overlays, and spectrograms.

Batch Processing: Helper functions to manage figure saving and closing for large datasets.

📂 File Overview

1. Analysis & Synchronization

The core logic for linking photometry data to behavior.

SyncInvestigationToPhotometry_calc.m: The primary calculation engine. It takes investigation analysis files and photomefilttry data, ers bouts based on criteria (duration, spacing), and calculates normalized statistics for specific behavioral targets (Investigation, Custom1-5).

SyncInvestigationToPhotometry.m: A wrapper/driver function that visualizes the synchronized data. It plots the normalized signal overlays for specific bouts.

SyncInvestigationToPhotometry_calc_old.m: Legacy version of the calculation logic (kept for reference/backward compatibility).

2. Visualization Tools

PlotAllStreamsFromFile.m: Generates subplots for every data stream found in the input file. Handles separation of functional signals and isosbestic controls.

PlotAllStreamsSpectrum.m: Generates spectrograms for all data streams to analyze frequency components over time.

SaveAndClosePlot.m: A utility function to streamline saving figures as .fig or .png and managing window cleanup.

3. Signal Processing & Smoothing

SmoothData.m: Applies a moving median/mean smoothing filter with configurable iterations.

SmoothDataLowess.m: Applies loess smoothing (locally weighted scatterplot smoothing) with configurable parameters.

PlotAllStreamsSmoothed.m: Visualizes raw data overlaid with smoothed data to assess the impact of different smoothing parameters.

SimulateSmoothing.m: A comparison script to visualize the differences between Lowess and Moving Mean algorithms side-by-side.

🛠️ Usage

Prerequisites

MATLAB (Signal Processing Toolbox recommended for spectrogram and smoothdata functions).

Basic Workflow

Inspect Data: Use PlotAllStreamsFromFile to check raw signal integrity.

Determine Smoothing: Use SimulateSmoothing or PlotAllStreamsSmoothed to decide on optimal smoothing parameters for your specific noise levels.

Run Synchronization: Use SyncInvestigationToPhotometry_calc to align your behavioral logs with the photometry signals.

Visualize Results: Use SyncInvestigationToPhotometry to generate Peri-Event Time Histograms (PETH) or overlaid bout plots.

📝 Notes on Data Structure

The scripts generally expect a data structure containing fields for each signal stream (e.g., x465A, x560D, Fi1r), where each field contains .data (signal vector) and .fs (sampling frequency).

📜 License

[Insert License Here, e.g., MIT]
