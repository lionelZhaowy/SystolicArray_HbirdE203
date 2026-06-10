################################################################################
# Automatically-generated file. Do not edit!
################################################################################

# Add inputs and outputs from these tool invocations to the build variables 
C_SRCS += \
../application/profiling/gcov.c \
../application/profiling/gprof.c \
../application/profiling/gprof_stub.c 

OBJS += \
./application/profiling/gcov.o \
./application/profiling/gprof.o \
./application/profiling/gprof_stub.o 

C_DEPS += \
./application/profiling/gcov.d \
./application/profiling/gprof.d \
./application/profiling/gprof_stub.d 


# Each subdirectory must supply rules for building sources it contributes
application/profiling/%.o: ../application/profiling/%.c
	@echo 'Building file: $<'
	@echo 'Invoking: GNU RISC-V Cross C Compiler'
	riscv-nuclei-elf-gcc -march=rv32imac -mabi=ilp32 -mcmodel=medany -mno-save-restore -O2 -ffunction-sections -fdata-sections -fno-common --specs=nano.specs --specs=nosys.specs  -g -D__IDE_RV_CORE=e203 -DSOC_HBIRDV2 -DDOWNLOAD_MODE=DOWNLOAD_MODE_ILM -DDOWNLOAD_MODE_STRING=\"ILM\" -DBOARD_DDR200T -I"D:\Personal_Files\RISC_Proj\Nuclei_prj202212\E203_128kB\NICE_Systolic_MNIST_profiling\hbird_sdk\NMSIS\Core\Include" -I"D:\Personal_Files\RISC_Proj\Nuclei_prj202212\E203_128kB\NICE_Systolic_MNIST_profiling\hbird_sdk\SoC\hbirdv2\Common\Include" -I"D:\Personal_Files\RISC_Proj\Nuclei_prj202212\E203_128kB\NICE_Systolic_MNIST_profiling\hbird_sdk\SoC\hbirdv2\Board\ddr200t\Include" -I"D:\Personal_Files\RISC_Proj\Nuclei_prj202212\E203_128kB\NICE_Systolic_MNIST_profiling\application" -std=gnu11 -pg -MMD -MP -MF"$(@:%.o=%.d)" -MT"$(@)" -c -o "$@" "$<"
	@echo 'Finished building: $<'
	@echo ' '


