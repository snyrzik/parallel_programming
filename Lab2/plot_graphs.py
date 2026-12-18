
import csv
import matplotlib.pyplot as plt


def main():
    with open("output/results.csv", "r") as file:
        data = list(csv.DictReader(file))

    threads = [1, 2, 4, 8]

    columns = ["Time", "Speedup", "Efficiency"]
    filenames = ["time_vs_size", "speedup", "efficiency"]

    for i in range(len(columns)):
        plt.figure()

        for p in threads:
            sizes = []
            values = []

            for row in data:
                if int(row["Threads"]) == p:
                    sizes.append(int(row["Size"]))
                    values.append(float(row[columns[i]]))

            plt.plot(sizes, values, marker="o", label=str(p) + " threads")

        plt.xlabel("Matrix size")
        plt.ylabel(columns[i])
        plt.title(columns[i])
        plt.legend()
        plt.grid()

        plt.savefig("output/" + filenames[i] + ".png")
        plt.close()


if __name__ == "__main__":
    main()
