import csv
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt


def main():
    data = {}
    with open("output/results.csv", "r") as file:
        for row in csv.DictReader(file):
            key = (int(row["Size"]), row["Algorithm"], int(row["Block"]))
            data[key] = (float(row["Time"]), float(row["GFLOPS"]))

    sizes = sorted({key[0] for key in data})
    blocks = [8, 16, 32]
    algorithms = ["naive", "tiled"]

    for index, ylabel, filename in [
        (0, "Time (seconds)", "time_vs_size.png"),
        (1, "Performance (GFLOPS)", "gflops.png")
    ]:
        plt.figure(figsize=(10, 6))

        for algorithm in algorithms:
            for block in blocks:
                x = [n for n in sizes if (n, algorithm, block) in data]
                y = [data[(n, algorithm, block)][index] for n in x]
                plt.plot(x, y, marker="o", label=f"{algorithm} {block}x{block}")

        plt.xlabel("Matrix size N")
        plt.ylabel(ylabel)
        plt.grid(True)
        plt.legend()
        plt.tight_layout()
        plt.savefig("output/" + filename, dpi=150)
        plt.close()

    plt.figure(figsize=(10, 6))
    for block in blocks:
        x = [n for n in sizes if (n, "naive", block) in data and (n, "tiled", block) in data]
        y = [data[(n, "naive", block)][0] / data[(n, "tiled", block)][0] for n in x]
        plt.plot(x, y, marker="o", label=f"{block}x{block}")

    plt.axhline(1, color="gray", linestyle="--")
    plt.xlabel("Matrix size N")
    plt.ylabel("Speedup (naive / tiled)")
    plt.grid(True)
    plt.legend()
    plt.tight_layout()
    plt.savefig("output/algorithms_comparison.png", dpi=150)
    plt.close()

    print("Graphs saved to output/")


if __name__ == "__main__":
    main()
