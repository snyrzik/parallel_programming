import os
import sys
import numpy as np


def generate_matrices(n):
    os.makedirs("input", exist_ok=True)
    os.makedirs("output", exist_ok=True)

    for name in ["inputA.txt", "inputB.txt"]:
        matrix = np.round(np.random.uniform(-10, 10, (n, n)), 3)
        mask = np.random.rand(n, n) < 0.5
        matrix[mask] = np.round(matrix[mask])

        np.savetxt("input/" + name, matrix, fmt="%.3f",
                   header=str(n), comments="")

    print(f"Generated two matrices {n}x{n}")


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 200

    if n <= 0:
        raise ValueError("Invalid matrix size")

    generate_matrices(n)


if __name__ == "__main__":
    main()
