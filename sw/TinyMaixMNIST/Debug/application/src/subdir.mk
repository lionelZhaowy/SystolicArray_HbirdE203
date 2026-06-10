################################################################################
# Automatically-generated file. Do not edit!
################################################################################

# Add inputs and outputs from these tool invocations to the build variables 
C_SRCS += \
../application/src/tm_layers.c \
../application/src/tm_layers_O1.c \
../application/src/tm_layers_fp8.c \
../application/src/tm_model.c \
../application/src/tm_stat.c 

OBJS += \
./application/src/tm_layers.o \
./application/src/tm_layers_O1.o \
./application/src/tm_layers_fp8.o \
./application/src/tm_model.o \
./application/src/tm_stat.o 

C_DEPS += \
./application/src/tm_layers.d \
./application/src/tm_layers_O1.d \
./application/src/tm_layers_fp8.d \
./application/src/tm_model.d \
./application/src/tm_stat.d 


# Each subdirectory must supply rules for building sources it contributes
application/src/%.o: ../application/src/%.c
	@echo 'Building file: $<'
	@echo 'Invoking: GNU RISC-V Cross C Compiler'
	riscv-nuclei-elf-gcc -march=rv32imac -mabi=ilp32 -mcmodel=medany -mno-save-restore -O2 -ffunction-sections -fdata-sections -fno-common --specs=nano.specs --specs=nosys.specs  -g -D__IDE_RV_CORE=e203 -DSOC_HBIRDV2 -DDOWNLOAD_MODE=DOWNLOAD_MODE_ILM -DDOWNLOAD_MODE_STRING=\"ILM\" -DBOARD_DDR200T -I"D:\Personal_Files\RISC_Proj\Nuclei_prj\TinyMaixMNIST\hbird_sdk\NMSIS\Core\Include" -I"D:\Personal_Files\RISC_Proj\Nuclei_prj\TinyMaixMNIST\hbird_sdk\SoC\hbirdv2\Common\Include" -I"D:\Personal_Files\RISC_Proj\Nuclei_prj\TinyMaixMNIST\hbird_sdk\SoC\hbirdv2\Board\ddr200t\Include" -I"D:\Personal_Files\RISC_Proj\Nuclei_prj\TinyMaixMNIST\application" -std=gnu11 -MMD -MP -MF"$(@:%.o=%.d)" -MT"$(@)" -c -o "$@" "$<"
	@echo 'Finished building: $<'
	@echo ' '


