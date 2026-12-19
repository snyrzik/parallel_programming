#include <cuda_runtime.h>
#include <iostream>
#include <fstream>
#include <vector>
#include <string>
#include <stdexcept>
#include <iomanip>
#include <cstdlib>

void CheckCuda(cudaError_t error) {
    if (error != cudaSuccess) {
        throw std::runtime_error(cudaGetErrorString(error));
    }
}

void ReadMatrix(const std::string& filename, std::vector<double>& matrix, int& N) {
    std::ifstream file(filename);

    if (!file.is_open() || !(file >> N) || N <= 0 || N > 46340) {
        throw std::runtime_error("Cannot read matrix: " + filename);
    }

    matrix.resize(static_cast<std::size_t>(N) * N);

    for (int i = 0; i < N * N; ++i) {
        if (!(file >> matrix[i])) {
            throw std::runtime_error("Cannot read matrix element");
        }
    }
}

void WriteResults(const std::vector<double>& C, int N, int blockSize, const std::string& algorithm,double seconds) {
    std::ofstream matrix("output/outputC.txt");
    std::ofstream info("output/info.txt");

    if (!matrix || !info) {
        throw std::runtime_error("Cannot open output files");
    }

    matrix << N << "\n" << std::setprecision(17);

    for (int i = 0; i < N; ++i) {
        for (int j = 0; j < N; ++j) {
            matrix << C[i * N + j] << " ";
        }
        matrix << "\n";
    }

    std::size_t operations = static_cast<std::size_t>(N) * N * N;

    info << std::setprecision(12);
    info << "Matrix size: " << N << "x" << N << "\n";
    info << "Multiplications: " << operations << "\n";
    info << "Additions: " << operations << "\n";
    info << "Algorithm: " << algorithm << "\n";
    info << "Block size: " << blockSize << "x" << blockSize << "\n";
    info << "Time: " << seconds << " seconds\n";
    info << "GFLOPS: " << 2.0 * operations / seconds / 1e9 << "\n";
}


__global__ void MatrixMultiplication(const double* A, const double* B, double* C, int N) {

    int i = blockIdx.y * blockDim.y + threadIdx.y;
    int j = blockIdx.x * blockDim.x + threadIdx.x;

    if (i < N && j < N) {
        double sum = 0;

        for (int k = 0; k < N; ++k) {
            sum += A[i * N + k] * B[k * N + j];
        }

        C[i * N + j] = sum;
    }
}

template<int BLOCK>
__global__ void BlockMatrixMultiplication(const double* A, const double* B, double* C, int N) {

    __shared__ double blockA[BLOCK][BLOCK];
    __shared__ double blockB[BLOCK][BLOCK];

    int x = threadIdx.x;
    int y = threadIdx.y;

    int i = blockIdx.y * BLOCK + y;
    int j = blockIdx.x * BLOCK + x;

    double sum = 0;

    for (int start = 0; start < N; start += BLOCK) {
        blockA[y][x] = 0;
        blockB[y][x] = 0;

        if (i < N && start + x < N) {
            blockA[y][x] = A[i * N + start + x];
        }

        if (j < N && start + y < N) {
            blockB[y][x] = B[(start + y) * N + j];
        }

        __syncthreads();

        for (int k = 0; k < BLOCK; ++k) {
            sum += blockA[y][k] * blockB[k][x];
        }

        __syncthreads();
    }

    if (i < N && j < N) {
        C[i * N + j] = sum;
    }
}

void RunKernel(double* A, double* B, double* C, int N, int blockSize, const std::string& algorithm) {

    dim3 threads(blockSize, blockSize);

    int gridSize = (N + blockSize - 1) / blockSize;

    dim3 blocks(gridSize, gridSize);

    if (algorithm == "naive") {
        MatrixMultiplication<<<blocks, threads>>>(A, B, C, N);
    }
    else if (blockSize == 8) {
        BlockMatrixMultiplication<8><<<blocks, threads>>>(A, B, C, N);
    }
    else if (blockSize == 16) {
        BlockMatrixMultiplication<16><<<blocks, threads>>>(A, B, C, N);
    }
    else {
        BlockMatrixMultiplication<32><<<blocks, threads>>>(A, B, C, N);
    }

    CheckCuda(cudaGetLastError());
}


int main(int argc, char* argv[]) {
    int blockSize = argc > 1 ? std::atoi(argv[1]) : 16;
    std::string algorithm = argc > 2 ? argv[2] : "naive";

    if ((blockSize != 8 && blockSize != 16 && blockSize != 32) ||
        (algorithm != "naive" && algorithm != "tiled")) {
        std::cout << "Usage: ./program <8|16|32> <naive|tiled>\n";
        return 1;
    }

    std::vector<double> A, B, C;
    int N = 0, sizeB = 0;

    double* d_A = nullptr;
    double* d_B = nullptr;
    double* d_C = nullptr;

    cudaEvent_t start = nullptr, stop = nullptr;
    int result = 0;

    try {
        ReadMatrix("input/inputA.txt", A, N);
        ReadMatrix("input/inputB.txt", B, sizeB);

        if (N != sizeB) {
            throw std::runtime_error("Matrix sizes do not match");
        }

        C.resize(A.size());

        std::size_t bytes = A.size() * sizeof(double);

        CheckCuda(cudaMalloc((void**)&d_A, bytes));
        CheckCuda(cudaMalloc((void**)&d_B, bytes));
        CheckCuda(cudaMalloc((void**)&d_C, bytes));

        CheckCuda(cudaMemcpy(d_A, A.data(), bytes, cudaMemcpyHostToDevice));
        CheckCuda(cudaMemcpy(d_B, B.data(), bytes, cudaMemcpyHostToDevice));

        RunKernel(d_A, d_B, d_C, N, blockSize, algorithm);
        CheckCuda(cudaDeviceSynchronize());

        cudaEventCreate(&start);
        cudaEventCreate(&stop);

        cudaEventRecord(start);

        RunKernel(d_A, d_B, d_C, N, blockSize, algorithm);

        cudaEventRecord(stop);
        CheckCuda(cudaEventSynchronize(stop));

        float ms = 0;
        CheckCuda(cudaEventElapsedTime(&ms, start, stop));

        double seconds = ms / 1000.0;

        if (seconds <= 0) {
            throw std::runtime_error("Invalid execution time");
        }

        CheckCuda(cudaMemcpy(C.data(), d_C, bytes, cudaMemcpyDeviceToHost));

        WriteResults(C, N, blockSize, algorithm, seconds);

        std::cout << N << " " << algorithm << " "
                  << blockSize << " " << seconds << " seconds\n";
    }
    catch (const std::exception& error) {
        std::cout << "Error: " << error.what() << "\n";
        result = 1;
    }

    if (d_A) cudaFree(d_A);
    if (d_B) cudaFree(d_B);
    if (d_C) cudaFree(d_C);

    if (start) cudaEventDestroy(start);
    if (stop) cudaEventDestroy(stop);

    return result;
}