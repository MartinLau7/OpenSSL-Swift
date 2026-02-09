internal import COpenSSL

extension BigNumber: Comparable {
    public static func == (lhs: BigNumber, rhs: BigNumber) -> Bool {
        lhs.compare(with: rhs) == 0
    }

    public static func != (lhs: BigNumber, rhs: BigNumber) -> Bool {
        lhs.compare(with: rhs) != 0
    }

    public static func > (lhs: BigNumber, rhs: BigNumber) -> Bool {
        lhs.compare(with: rhs) > 0
    }

    public static func < (lhs: BigNumber, rhs: BigNumber) -> Bool {
        lhs.compare(with: rhs) < 0
    }

    public static func >= (lhs: BigNumber, rhs: BigNumber) -> Bool {
        lhs.compare(with: rhs) >= 0
    }

    public static func <= (lhs: BigNumber, rhs: BigNumber) -> Bool {
        lhs.compare(with: rhs) <= 0
    }

    private func compare(with other: BigNumber) -> Int32 {
        BN_cmp(bigNum, other.bigNum)
    }
}
