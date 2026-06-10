// See LICENSE for license details.
#include <stdio.h>
#include <time.h>
#include <stdlib.h>
#include <stdint.h>
#include "hbird_sdk_soc.h"

#include "insn.h"

int main(void)
{
	int8_t array_W_orig[ARRAY_SIZE][ARRAY_SIZE] = {
			{62, 71, -105, 119, -110, -60, -24, -33, -90, -57, 45, 41, 106, 103, -81, -41},
			{-63, -100, 36, 63, 4, 109, 100, -127, 63, -75, 116, 3, -11, 110, -36, 115},
			{-51, 81, 88, -53, -96, -62, 3, -62, -47, 49, -122, 115, -33, -109, 35, 25},
			{57, 109, -115, -27, 15, 74, 62, -83, 30, 109, 94, 87, -44, 56, -105, 113},
			{-78, 71, -13, -90, 113, 52, -66, 15, 112, -52, 108, 36, -60, -15, 89, -44},
			{-50, -128, -98, -60, -98, -44, -82, 88, -107, -32, 109, -51, 43, 62, -79, -67},
			{-53, 54, -54, 42, -25, 39, 56, 22, 46, -58, -100, -22, -11, -70, 122, 40},
			{31, 58, 40, 70, -67, -16, -39, 35, -96, 90, -123, 31, 73, -79, 68, -30},
			{-118, -41, -39, 56, 70, -120, -20, -123, 42, -116, 95, -112, -69, -83, 10, 49},
			{-28, -110, -81, 52, -39, 93, -90, -26, 75, 71, -29, -112, 113, -63, -66, -108},
			{-69, 101, 112, 63, -85, -112, -8, -115, 54, 125, 10, -87, 124, 97, 66, -119},
			{71, -22, 107, -85, -120, -84, -16, -7, 53, 23, -50, -54, -67, -111, -22, -40},
			{-48, -35, 43, 68, -74, 33, -2, -63, -54, -103, -83, 7, -72, -128, 10, -43},
			{-7, -11, -128, 61, -75, 116, 37, 47, 55, 42, -115, -64, -32, -70, 62, -48},
			{-49, -60, -27, -32, 47, -48, 122, 8, -118, -22, 7, -21, 3, -44, 29, 46},
			{-21, 12, 110, 101, 87, 98, -121, -87, 107, 30, -42, -44, 1, -95, 29, -90},
	};

	int8_t array_A_orig[ARRAY_SIZE][ARRAY_SIZE] = {
			{51, -94, -15, -71, -91, -66, 125, -11, -72, -53, -38, -93, -65, -91, 125, 48},
			{35, -62, -16, -60, 103, 97, -93, 126, -125, 4, -82, -113, -69, 69, -45, 122},
			{103, -54, 77, 101, -123, -58, -45, -121, -124, -5, 103, 27, -45, -89, -93, 11},
			{-1, -49, 5, -81, -123, 4, 82, 16, -114, 32, 37, 23, -20, 103, -22, -21},
			{32, -58, 119, -21, 44, -89, 107, -52, -55, -34, -110, -8, 42, 87, 107, 121},
			{32, -53, -58, -68, -49, 69, 89, 70, -117, 65, 51, 40, 96, 93, 48, 80},
			{-18, -117, -73, 51, 74, -50, 116, 35, -74, 125, 8, -35, 30, -74, -17, 71},
			{-43, -92, 28, 0, 48, -61, -61, 41, 27, 67, 121, 98, -107, 95, 70, 12},
			{87, 61, 103, -108, -61, -128, 105, -73, 100, -54, -25, -66, 100, 3, 118, -106},
			{-15, 111, 12, -112, 107, -37, 113, -65, 6, 102, -27, -25, 19, 25, 95, -17},
			{-56, -18, 60, 39, -114, 122, -48, 17, 0, 28, -65, -98, 20, -100, 9, 106},
			{42, 10, 1, 14, -68, 17, -15, 15, -115, 99, 109, 96, 123, -109, -10, -21},
			{82, -81, 46, -2, -100, 30, 112, 23, -47, 118, -65, 118, 38, -8, 112, 123},
			{105, 81, 72, -69, -34, -36, 25, 62, -34, 108, -91, -62, 87, 6, -14, -79},
			{-107, 15, 98, 8, -32, 98, -63, 15, 8, -43, 28, -96, -50, -124, -98, 44},
			{-98, 15, 114, -80, -87, -77, 91, 40, -113, 15, -108, 23, 94, 40, -85, 6},
	};

	int32_t array_Y_orig[ARRAY_SIZE][ARRAY_SIZE];

	int array_W[ARRAY_SIZE][COL_LEN] = {
			{0x3e479777, 0x92c4e8df, 0xa6c72d29, 0x6a67afd7},
			{0xc19c243f, 0x046d6481, 0x3fb57403, 0xf56edc73},
			{0xcd5158cb, 0xa0c203c2, 0xd1318673, 0xdf932319},
			{0x396d8de5, 0x0f4a3ead, 0x1e6d5e57, 0xd4389771},
			{0xb247f3a6, 0x7134be0f, 0x70cc6c24, 0xc4f159d4},
			{0xce809ec4, 0x9ed4ae58, 0x95e06dcd, 0x2b3eb1bd},
			{0xcb36ca2a, 0xe7273816, 0x2ec69cea, 0xf5ba7a28},
			{0x1f3a2846, 0xbdf0d923, 0xa05a851f, 0x49b144e2},
			{0x8ad7d938, 0x4688ec85, 0x2a8c5f90, 0xbbad0a31},
			{0xe492af34, 0xd95da6e6, 0x4b47e390, 0x71c1be94},
			{0xbb65703f, 0xab90f88d, 0x367d0aa9, 0x7c614289},
			{0x47ea6bab, 0x88acf0f9, 0x3517ceca, 0xbd91ead8},
			{0xd0dd2b44, 0xb621fec1, 0xca99ad07, 0xb8800ad5},
			{0xf9f5803d, 0xb574252f, 0x372a8dc0, 0xe0ba3ed0},
			{0xcfc4e5e0, 0x2fd07a08, 0x8aea07eb, 0x03d41d2e},
			{0xeb0c6e65, 0x576287a9, 0x6b1ed6d4, 0x01a11da6},
	};

	int array_A[ARRAY_SIZE][COL_LEN] = {
			{0x33a2f1b9, 0xa5be7df5, 0xb8cbdaa3, 0xbfa57d30},
			{0x23c2f0c4, 0x6761a37e, 0x8304ae8f, 0xbb45d37a},
			{0x67ca4d65, 0x85c6d387, 0x84fb671b, 0xd3a7a30b},
			{0xffcf05af, 0x85045210, 0x8e202517, 0xec67eaeb},
			{0x20c677eb, 0x2ca76bcc, 0xc9de92f8, 0x2a576b79},
			{0x20cbc6bc, 0xcf455946, 0x8b413328, 0x605d3050},
			{0xee8bb733, 0x4ace7423, 0xb67d08dd, 0x1eb6ef47},
			{0xd5a41c00, 0x30c3c329, 0x1b437962, 0x955f460c},
			{0x573d6794, 0xc38069b7, 0x64cae7be, 0x64037696},
			{0xf16f0c90, 0x6bdb71bf, 0x0666e5e7, 0x13195fef},
			{0xc8ee3c27, 0x8e7ad011, 0x001cbf9e, 0x149c096a},
			{0x2a0a010e, 0xbc11f10f, 0x8d636d60, 0x7b93f6eb},
			{0x52af2efe, 0x9c1e7017, 0xd176bf76, 0x26f8707b},
			{0x695148bb, 0xdedc193e, 0xde6ca5c2, 0x5706f2b1},
			{0x950f6208, 0xe062c10f, 0x08d51ca0, 0xce849e2c},
			{0x9e0f72b0, 0xa9b35b28, 0x8f0f9417, 0x5e28ab06},
	};

	int array_Y[ARRAY_SIZE][ARRAY_SIZE];


	unsigned int begin_instret, end_instret, instret_normal_orig, instret_normal, instret_nice;
	unsigned int begin_cycle,   end_cycle,   cycle_normal_orig,   cycle_normal,   cycle_nice;

	printf("**********************************************\n");
	printf("** begin to matrix multiplication:  A x W  using ordinary loop_orig\n");
	for (int i = 0; i < ARRAY_SIZE; i++) {
		for (int j = 0; j < ARRAY_SIZE; j++) {
			array_Y_orig[i][j] = 0;
		}
	}

	begin_instret =  __get_rv_instret();
	begin_cycle   =  __get_rv_cycle();

	normal_case_orig(array_A_orig, array_W_orig, array_Y_orig);

	end_instret = __get_rv_instret();
	end_cycle   = __get_rv_cycle();

	instret_normal_orig = end_instret - begin_instret;
	cycle_normal_orig = end_cycle - begin_cycle;
	printf("\n\n");

	printf("**********************************************\n");
	printf("** begin to matrix multiplication:  A x W  using ordinary loop\n");
	for (int i = 0; i < ARRAY_SIZE; i++) {
		for (int j = 0; j < ARRAY_SIZE; j++) {
			array_Y[i][j] = 0;
		}
	}

	begin_instret =  __get_rv_instret();
	begin_cycle   =  __get_rv_cycle();

	normal_case(array_A, array_W, array_Y);

	end_instret = __get_rv_instret();
	end_cycle   = __get_rv_cycle();

	instret_normal = end_instret - begin_instret;
	cycle_normal = end_cycle - begin_cycle;
	printf("\n\n");

	printf("**********************************************\n");
	printf("** begin to matrix multiplication:  A x W  using nice loop\n");
	for (int i = 0; i < ARRAY_SIZE; i++) {
		for (int j = 0; j < ARRAY_SIZE; j++) {
			array_Y[i][j] = 0;
		}
	}

	begin_instret =  __get_rv_instret();
	begin_cycle   =  __get_rv_cycle();

	nice_case(array_A, array_W, array_Y);

	end_instret = __get_rv_instret();
	end_cycle   = __get_rv_cycle();

	instret_nice = end_instret - begin_instret;
	cycle_nice   = end_cycle - begin_cycle;

	printf("**********************************************\n");
	printf("** performance list \n");

	printf("\t normal_orig: \n");
	printf("\t      instret_orig: %d, cycle: %d \n", instret_normal_orig, cycle_normal_orig);
	printf("\t normal: \n");
	printf("\t      instret: %d, cycle: %d \n", instret_normal, cycle_normal);
	printf("\t nice  : \n");
	printf("\t      instret: %d, cycle: %d \n", instret_nice  , cycle_nice  );

	return 0;
}


