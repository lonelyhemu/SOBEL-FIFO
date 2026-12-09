# Parameterized Streaming Sobel Edge-Detection Pipeline

**A Parameterized Streaming Sobel Edge-Detection Pipeline with Backpressure-Tolerant FIFO Buffering**

This repository contains the RTL implementation, simulation testbench, synthesis scripts, experimental results, and figure-generation resources for a parameterized streaming Sobel edge-detection pipeline.

## 1. Project Overview

The design implements a streaming Sobel edge-detection pipeline using a 3×3 pixel window, line buffers, gradient computation, magnitude approximation, and output saturation.

The architecture includes:

- Parameterized image dimensions (`W`, `H`)
- Two line buffers for 3×3 window generation
- Sobel gradient computation (`Gx` and `Gy`)
- Approximate gradient magnitude calculation
- Output saturation to 8 bits
- FIFO-based output buffering
- Valid/ready streaming control and backpressure handling

## 2. Repository Structure

```text
SOBEL-FIFO/
├── README.md
├── README.txt
├── rtl/
│   └── design.sv
├── testbench/
│   └── tb.sv
├── synthesis/
│   ├── run.ys
│   └── synthesis reports
├── simulation_logs/
│   └── simulation and diagnostic logs
├── results/
│   ├── results.txt
│   ├── results_table.csv
│   └── results_table_generated.csv
├── figures/
│   ├── make_figs.py
│   ├── make_figs_original_backup.py
│   ├── original/
│   ├── final/
│   └── generated PDF figures
└── development_history/
    ├── experiment_sources/
    └── rtl_versions/
```

## 3. RTL Modules

The main RTL source is `rtl/design.sv`.

It contains the following modules:

| Module | Description |
|---|---|
| `sobel3x3` | Streaming Sobel edge-detection processing |
| `axis_fifo` | FIFO buffering |
| `axis_slave` | Output-side interface and buffering control |
| `top` | Top-level integration |

## 4. Simulation and Verification

The simulation testbench is located at:

`testbench/tb.sv`

It includes 12 configurations:

- 8 configurations with irregular sink stalls, covering four image dimensions and two FIFO depths.
- 4 always-ready sink configurations used as throughput baselines.

The testbench checks output pixels against a software-style golden reference, mismatch counts, frame timing, and TLAST behavior.

### Running the simulation

With Icarus Verilog installed, run from the repository root:

```bash
iverilog -g2012 -o sim rtl/design.sv testbench/tb.sv
vvp sim
```

Recorded simulation outputs are available in `simulation_logs/` and `results/`.

## 5. Synthesis

The Yosys synthesis script is located at:

`synthesis/run.ys`

Run it from the synthesis directory:

```bash
cd synthesis
yosys -s run.ys
```

The synthesis reports and historical output files are retained in this directory.

## 6. Experimental Results

The repository includes simulation results for image dimensions:

- 32 × 24
- 64 × 48
- 128 × 96
- 320 × 240

The experiments include FIFO-depth comparisons and always-ready versus irregular-stall sink conditions.

See `results/results.txt` and `results/results_table.csv` for recorded results.

## 7. Figure Generation

The figure-generation script is:

`figures/make_figs.py`

Dependencies:

- Python 3
- NumPy
- Matplotlib

Run from the repository root:

```bash
python figures/make_figs.py
```

Generated PNG and PDF figures are stored in `figures/`. The generated CSV is stored separately from the original experimental table.

## 8. Development History

The `development_history/` directory preserves earlier experiment sources and RTL versions for reference and traceability.

These files are retained as development records and should not be confused with the primary RTL implementation.

## 9. Data Availability

The RTL source code, testbench, synthesis scripts, simulation logs, and figure-generation scripts supporting this study are available in this repository:

https://github.com/lonelyhemu/SOBEL-FIFO

## 10. Tools

- SystemVerilog
- Icarus Verilog
- Yosys
- Python
- NumPy
- Matplotlib

---

**Repository:** [SOBEL-FIFO](https://github.com/lonelyhemu/SOBEL-FIFO)