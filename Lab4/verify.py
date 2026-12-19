import numpy as np


def read_matrix(filename):
    with open(filename, "r") as file:
        n = int(file.readline())
        matrix = np.loadtxt(file, ndmin=2)

    if n <= 0 or matrix.shape != (n, n):
        raise ValueError("Invalid matrix in " + filename)

    return matrix


def verify_matrix(expected):
    c = read_matrix("output/outputC.txt")

    if c.shape == expected.shape and np.allclose(c, expected, rtol=1e-9, atol=1e-8):
        print("PASS: matrices match")
    else:
        raise ValueError("FAIL: matrices do not match")


def main():
    a = read_matrix("input/inputA.txt")
    b = read_matrix("input/inputB.txt")
    verify_matrix(a @ b)


if __name__ == "__main__":
    main()
