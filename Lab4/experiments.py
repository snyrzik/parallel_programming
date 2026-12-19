import csv
import os
import subprocess
from statistics import median
from generate import generate_matrices
from verify import read_matrix, verify_matrix


def read_time():
    with open("output/info.txt", "r") as file:
        for line in file:
            if line.startswith("Time:"):
                return float(line.split()[1])

    raise ValueError("Cannot read execution time")


def main():
    sizes = [200, 400, 800, 1200, 1600, 2000]
    blocks = [8, 16, 32]
    algorithms = ["naive", "tiled"]

    os.makedirs("output", exist_ok=True)
    with open("output/results.csv", "w", newline="") as file:
        writer = csv.writer(file)
        writer.writerow(["Size", "Algorithm", "Block", "Time", "GFLOPS"])

        for n in sizes:
            generate_matrices(n)
            expected = read_matrix("input/inputA.txt") @ read_matrix("input/inputB.txt")

            for algorithm in algorithms:
                for block in blocks:
                    times = []

                    for _ in range(3):
                        subprocess.run(["./program", str(block), algorithm], check=True)
                        times.append(read_time())
                        verify_matrix(expected)

                    seconds = median(times)
                    gflops = 2.0 * n * n * n / seconds / 1e9

                    writer.writerow([n, algorithm, block, seconds, gflops])
                    file.flush()
                    print(n, algorithm, block, seconds, gflops)


if __name__ == "__main__":
    main()
