# Micron DDR4 Simulation Model

12/28/2026 D. W. Hawkins (dwh@caltech.edu)

The KCU105 DDR4 component, kcu105_ddr4.sv, we created based on DDR4 model files downloaded from the Micron website, ddr4_verilog_models.zip, from within the directory ddr4_verilog_models/protected_modelsim. 

The Xilinx DDR controller "Open IP Example Design" files also includes the Micron DDR model files. The DDR model files are not located in the Vivado installation directory, but rather they are "hidden" in the IP files. These files are extracted using export_simulation.

Designs that use the kcu105_ddr4.sv need to generate the Micron DDR4 support files, eg., see pg047_sgmii_ddr4.

