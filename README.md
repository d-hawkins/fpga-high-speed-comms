# FPGA High-Speed Communications

12/22/2026 D. W. Hawkins (dwh@caltech.edu)

## Introduction

This repository contains IP cores for Field Programmable Gate Array (FPGA) High-Speed Communications, eg., Ethernet, USB3, PCIe, and transceivers.

## Git LFS Installation

This repository was created using the github web interface, then checked out using Windows 11 MinGW64 bash, and git LFS was installed using

~~~
$ git clone git@github.com:d-hawkins/fpga-high-speed-comms.git
$ cd fpga-high-speed-comms/
$ git lfs install
~~~

The .gitattributes file from another repo was then copied to this repo, and that file checked in.

~~~
$ git add .gitattributes
$ git commit -m "Git LFS tracking" .gitattributes
$ git push
~~~

The .gitattributes file contains file extension patterns for the majority of binary file types that could be checked into the repo (additional patterns can be added as needed).

