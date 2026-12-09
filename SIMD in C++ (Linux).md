
**SIMD (Single Instruction, Multiple Data)** is a CPU technique that executes one instruction on multiple data elements simultaneously.

Instead of processing numbers one by one, SIMD processes multiple numbers in parallel using special CPU registers.

### **1. Normal C++ vs SIMD**

**Normal approach (one at a time):**

```
#include <iostream>
using namespace std;

int main() {
    int a[4] = {1, 2, 3, 4};
    int b[4] = {5, 6, 7, 8};
    int c[4];

    for (int i = 0; i < 4; i++) {
        c[i] = a[i] + b[i];
    }

    for (int i = 0; i < 4; i++)
        cout << c[i] << " ";

    return 0;
}
```

Output:

```
6 8 10 12
```

### **2. SIMD using SSE (C++ Linux)**

SSE can perform operations on four 32-bit integers or four 32-bit floating-point numbers in one instruction (depending on the instruction).

Example using SSE for floating-point addition:

SIMD example

```
#include <iostream>
#include <immintrin.h>
using namespace std;

int main() {
    float a[4] = {1, 2, 3, 4};
    float b[4] = {5, 6, 7, 8};
    float c[4];

    // Load 4 floats into SIMD registers
    __m128 va = _mm_loadu_ps(a);
    __m128 vb = _mm_loadu_ps(b);

    // Add 4 floats simultaneously
    __m128 vc = _mm_add_ps(va, vb);

    // Store results
    _mm_storeu_ps(c, vc);

    for (int i = 0; i < 4; i++)
        cout << c[i] << " ";

    return 0;
}
```

Output:

```
6 8 10 12
```

### **3. Compile and run on Linux**

Save as `simd.cpp`.

```
g++ -O2 -msse -o simd simd.cpp
./simd
```

For SSE, most x86-64 Linux systems support it by default.

### **4. SIMD register types**

|Instruction set|Register size|Float values (32-bit)|
|---|---|---|
|SSE|128-bit|4|
|AVX|256-bit|8|
|AVX2|256-bit|8|
|AVX-512|512-bit|16|

### **5. Where is SIMD used?**

- Image and video processing
    
- Gaming and graphics
    
- Machine learning
    
- Audio processing
    
- Scientific calculations
    
- Matrix operations
    

### **6. Important SIMD instructions**

|Instruction|Meaning|
|---|---|
|`_mm_add_ps()`|Add 4 floats|
|`_mm_sub_ps()`|Subtract 4 floats|
|`_mm_mul_ps()`|Multiply 4 floats|
|`_mm_div_ps()`|Divide 4 floats|
|`_mm_loadu_ps()`|Load 4 floats|
|`_mm_storeu_ps()`|Store 4 floats|

**Remember:**

- SISD = Single Instruction, Single Data.
    
- SIMD = Single Instruction, Multiple Data.
    
- SIMD improves performance by processing multiple data elements using one instruction.
    

**Key idea:** One instruction + multiple data = SIMD.