################################################################################
# Automatically-generated file. Do not edit!
################################################################################

# Add inputs and outputs from these tool invocations to the build variables 
C_SRCS += \
../application/main.c \
../application/tm_layers.c \
../application/tm_layers_O1.c \
../application/tm_layers_fp8.c \
../application/tm_model.c \
../application/tm_stat.c 

OBJS += \
./application/main.o \
./application/tm_layers.o \
./application/tm_layers_O1.o \
./application/tm_layers_fp8.o \
./application/tm_model.o \
./application/tm_stat.o 

C_DEPS += \
./application/main.d \
./application/tm_layers.d \
./application/tm_layers_O1.d \
./application/tm_layers_fp8.d \
./application/tm_model.d \
./application/tm_stat.d 


# Each subdirectory must supply rules for building sources it contributes
application/%.o: ../application/%.c
	@echo 'Building file: $<'
	@echo 'Invoking: GNU RISC-V Cross C Compiler'
	riscv-nuclei-elf-gcc -march=rv32imac -mabi=ilp32 -mcmodel=medany -mno-save-restore -O2 -ffunction-sections -fdata-sections -fno-common --specs=nano.specs --specs=nosys.specs -u _printf_float -u _scanf_float  -g -D__IDE_RV_CORE=e203 -DSOC_HBIRDV2 -DDOWNLOAD_MODE=DOWNLOAD_MODE_ILM -DDOWNLOAD_MODE_STRING=\"ILM\" -DBOARD_DDR200T -I"D:\Personal_Files\RISC_Proj\Nuclei_prj202212\E203_128kB\TinyMaixMNIST\hbird_sdk\NMSIS\Core\Include" -I"D:\Personal_Files\RISC_Proj\Nuclei_prj202212\E203_128kB\TinyMaixMNIST\hbird_sdk\SoC\hbirdv2\Common\Include" -I"D:\Personal_Files\RISC_Proj\Nuclei_prj202212\E203_128kB\TinyMaixMNIST\hbird_sdk\SoC\hbirdv2\Board\ddr200t\Include" -I"D:\Personal_Files\RISC_Proj\Nuclei_prj202212\E203_128kB\TinyMaixMNIST\application" -std=gnu11 -MMD -MP -MF"$(@:%.o=%.d)" -MT"$(@)" -c -o "$@" "$<"
	@echo 'Finished building: $<'
	@echo ' '


