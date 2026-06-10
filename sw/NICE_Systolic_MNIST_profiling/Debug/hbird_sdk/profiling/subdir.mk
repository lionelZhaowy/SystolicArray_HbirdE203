################################################################################
# Automatically-generated file. Do not edit!
################################################################################

# Add inputs and outputs from these tool invocations to the build variables 
C_SRCS += \
../hbird_sdk/profiling/gcov.c \
../hbird_sdk/profiling/gprof.c \
../hbird_sdk/profiling/gprof_stub.c 

OBJS += \
./hbird_sdk/profiling/gcov.o \
./hbird_sdk/profiling/gprof.o \
./hbird_sdk/profiling/gprof_stub.o 

C_DEPS += \
./hbird_sdk/profiling/gcov.d \
./hbird_sdk/profiling/gprof.d \
./hbird_sdk/profiling/gprof_stub.d 


# Each subdirectory must supply rules for building sources it contributes
hbird_sdk/profiling/%.o: ../hbird_sdk/profiling/%.c
	@echo 'Building file: $<'
	@echo 'Invoking: GNU RISC-V Cross C Compiler'
	riscv-nuclei-elf-gcc -march=rv32imac -mabi=ilp32 -mcmodel=medany -mno-save-restore -O2 -ffunction-sections -fdata-sections -fno-common --specs=nano.specs --specs=nosys.specs  -g -D__IDE_RV_CORE=e203 -DSOC_HBIRDV2 -DDOWNLOAD_MODE=DOWNLOAD_MODE_ILM -DDOWNLOAD_MODE_STRING=\"ILM\" -DBOARD_DDR200T -I"D:\Personal_Files\RISC_Proj\Nuclei_prj202212\E203_128kB\NICE_Systolic_MNIST_profiling\hbird_sdk\NMSIS\Core\Include" -I"D:\Personal_Files\RISC_Proj\Nuclei_prj202212\E203_128kB\NICE_Systolic_MNIST_profiling\hbird_sdk\profiling" -I"D:\Personal_Files\RISC_Proj\Nuclei_prj202212\E203_128kB\NICE_Systolic_MNIST_profiling\hbird_sdk\SoC\hbirdv2\Common\Include" -I"D:\Personal_Files\RISC_Proj\Nuclei_prj202212\E203_128kB\NICE_Systolic_MNIST_profiling\hbird_sdk\SoC\hbirdv2\Board\ddr200t\Include" -I"D:\Personal_Files\RISC_Proj\Nuclei_prj202212\E203_128kB\NICE_Systolic_MNIST_profiling\application" -std=gnu11 -MMD -MP -MF"$(@:%.o=%.d)" -MT"$(@)" -c -o "$@" "$<"
	@echo 'Finished building: $<'
	@echo ' '


