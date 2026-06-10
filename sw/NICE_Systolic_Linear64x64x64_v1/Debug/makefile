################################################################################
# Automatically-generated file. Do not edit!
################################################################################

-include ../makefile.init

RM := rm -rf

# All of the sources participating in the build are defined here
-include sources.mk
-include hbird_sdk/SoC/hbirdv2/Common/Source/Stubs/subdir.mk
-include hbird_sdk/SoC/hbirdv2/Common/Source/GCC/subdir.mk
-include hbird_sdk/SoC/hbirdv2/Common/Source/Drivers/subdir.mk
-include hbird_sdk/SoC/hbirdv2/Common/Source/subdir.mk
-include application/subdir.mk
-include subdir.mk
-include objects.mk

ifneq ($(MAKECMDGOALS),clean)
ifneq ($(strip $(CC_DEPS)),)
-include $(CC_DEPS)
endif
ifneq ($(strip $(C++_DEPS)),)
-include $(C++_DEPS)
endif
ifneq ($(strip $(C_UPPER_DEPS)),)
-include $(C_UPPER_DEPS)
endif
ifneq ($(strip $(CXX_DEPS)),)
-include $(CXX_DEPS)
endif
ifneq ($(strip $(ASM_DEPS)),)
-include $(ASM_DEPS)
endif
ifneq ($(strip $(S_UPPER_DEPS)),)
-include $(S_UPPER_DEPS)
endif
ifneq ($(strip $(C_DEPS)),)
-include $(C_DEPS)
endif
ifneq ($(strip $(CPP_DEPS)),)
-include $(CPP_DEPS)
endif
endif

-include ../makefile.defs

# Add inputs and outputs from these tool invocations to the build variables 
SECONDARY_FLASH += \
NICE_Systolic_Linear64x64x64_v1.hex \

SECONDARY_LIST += \
NICE_Systolic_Linear64x64x64_v1.lst \

SECONDARY_SIZE += \
NICE_Systolic_Linear64x64x64_v1.siz \


# All Target
all: NICE_Systolic_Linear64x64x64_v1.elf secondary-outputs

# Tool invocations
NICE_Systolic_Linear64x64x64_v1.elf: $(OBJS) $(USER_OBJS)
	@echo 'Building target: $@'
	@echo 'Invoking: GNU RISC-V Cross C++ Linker'
	riscv-nuclei-elf-g++ -march=rv32imac -mabi=ilp32 -mcmodel=medany -mno-save-restore -O2 -ffunction-sections -fdata-sections -fno-common --specs=nano.specs --specs=nosys.specs  -g -T "D:\Personal_Files\RISC_Proj\Nuclei_prj202212\E203_128kB\NICE_Systolic_Linear64x64x64_v1\hbird_sdk\SoC\hbirdv2\Board\ddr200t\Source\GCC\gcc_hbirdv2_ilm.ld" -nostartfiles -Xlinker --gc-sections -Wl,-Map,"NICE_Systolic_Linear64x64x64_v1.map" -u _isatty -u _write -u _sbrk -u _read -u _close -u _fstat -u _lseek -o "NICE_Systolic_Linear64x64x64_v1.elf" $(OBJS) $(USER_OBJS) $(LIBS)
	@echo 'Finished building target: $@'
	@echo ' '
	$(MAKE) --no-print-directory post-build

NICE_Systolic_Linear64x64x64_v1.hex: NICE_Systolic_Linear64x64x64_v1.elf
	@echo 'Invoking: GNU RISC-V Cross Create Flash Image'
	riscv-nuclei-elf-objcopy -O ihex "NICE_Systolic_Linear64x64x64_v1.elf"  "NICE_Systolic_Linear64x64x64_v1.hex"
	@echo 'Finished building: $@'
	@echo ' '

NICE_Systolic_Linear64x64x64_v1.lst: NICE_Systolic_Linear64x64x64_v1.elf
	@echo 'Invoking: GNU RISC-V Cross Create Listing'
	riscv-nuclei-elf-objdump --source --all-headers --demangle --line-numbers --wide "NICE_Systolic_Linear64x64x64_v1.elf" > "NICE_Systolic_Linear64x64x64_v1.lst"
	@echo 'Finished building: $@'
	@echo ' '

NICE_Systolic_Linear64x64x64_v1.siz: NICE_Systolic_Linear64x64x64_v1.elf
	@echo 'Invoking: GNU RISC-V Cross Print Size'
	riscv-nuclei-elf-size --format=berkeley "NICE_Systolic_Linear64x64x64_v1.elf"
	@echo 'Finished building: $@'
	@echo ' '

# Other Targets
clean:
	-$(RM) $(CC_DEPS)$(C++_DEPS)$(OBJS)$(C_UPPER_DEPS)$(CXX_DEPS)$(SECONDARY_FLASH)$(SECONDARY_LIST)$(SECONDARY_SIZE)$(ASM_DEPS)$(S_UPPER_DEPS)$(C_DEPS)$(CPP_DEPS) NICE_Systolic_Linear64x64x64_v1.elf
	-@echo ' '

post-build:
	-riscv-nuclei-elf-objcopy -O verilog "NICE_Systolic_Linear64x64x64_v1.elf" "NICE_Systolic_Linear64x64x64_v1.verilog";sed -i 's/@800/@000/g' "NICE_Systolic_Linear64x64x64_v1.verilog"; sed -i 's/@00002FB8/@00002000/g' "NICE_Systolic_Linear64x64x64_v1.verilog"; riscv-nuclei-elf-objdump -S -D "NICE_Systolic_Linear64x64x64_v1.elf" > "NICE_Systolic_Linear64x64x64_v1.dump"; riscv-nuclei-elf-objdump -d  "NICE_Systolic_Linear64x64x64_v1.elf" > "NICE_Systolic_Linear64x64x64_v1.dasm"
	-@echo ' '

secondary-outputs: $(SECONDARY_FLASH) $(SECONDARY_LIST) $(SECONDARY_SIZE)

.PHONY: all clean dependents post-build

-include ../makefile.targets
