pragma solidity ^0.8.20;

interface IERC20Minimal {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

contract LendingPool {
    struct Position {
        uint256 deposited;
        uint256 borrowed;
        uint256 lastAccrued;
    }

    uint256 public constant MAX_LTV_BPS = 7500;
    uint256 public constant LIQ_THRESHOLD_BPS = 8000;
    uint256 public constant LIQ_BONUS_BPS = 500;
    uint256 public constant BPS = 10000;

    uint256 public constant INTEREST_RATE_PER_SECOND = 1e9;

    address public immutable collateralToken;
    address public immutable debtToken;
    address public owner;

    uint256 public collateralPrice;

    mapping(address => Position) public positions;

    event Deposit(address indexed user, uint256 amount);
    event Borrow(address indexed user, uint256 amount);
    event Repay(address indexed user, uint256 amount);
    event Withdraw(address indexed user, uint256 amount);
    event Liquidate(address indexed liquidator, address indexed user, uint256 repaid, uint256 collateralSeized);
    event PriceUpdated(uint256 newPrice);

    modifier onlyOwner() {
        require(msg.sender == owner, "not owner");
        _;
    }

    constructor(address _collateralToken, address _debtToken, uint256 _initialPrice) {
        require(_collateralToken != address(0) && _debtToken != address(0), "zero address");
        require(_collateralToken != _debtToken, "same token");
        require(_initialPrice > 0, "bad price");
        owner = msg.sender;
        collateralToken = _collateralToken;
        debtToken = _debtToken;
        collateralPrice = _initialPrice;
    }

    function setCollateralPrice(uint256 newPrice) external onlyOwner {
        require(newPrice > 0, "bad price");
        collateralPrice = newPrice;
        emit PriceUpdated(newPrice);
    }

    function deposit(uint256 amount) external {
        require(amount > 0, "zero amount");

        Position storage p = positions[msg.sender];
        if (p.lastAccrued == 0) {
            p.lastAccrued = block.timestamp;
        }

        require(IERC20Minimal(collateralToken).transferFrom(msg.sender, address(this), amount), "transfer failed");
        p.deposited += amount;

        emit Deposit(msg.sender, amount);
    }

    function borrow(uint256 amount) external {
        require(amount > 0, "zero amount");

        _accrue(msg.sender);
        uint256 available = availableBorrow(msg.sender);
        require(amount <= available, "ltv exceeded");

        Position storage p = positions[msg.sender];
        p.borrowed += amount;
        require(IERC20Minimal(debtToken).transfer(msg.sender, amount), "pool liquidity low");

        emit Borrow(msg.sender, amount);
    }

    function repay(uint256 amount) external {
        require(amount > 0, "zero amount");

        _accrue(msg.sender);
        Position storage p = positions[msg.sender];
        require(p.borrowed > 0, "no debt");

        uint256 repayAmount = amount > p.borrowed ? p.borrowed : amount;
        require(IERC20Minimal(debtToken).transferFrom(msg.sender, address(this), repayAmount), "transfer failed");
        p.borrowed -= repayAmount;

        emit Repay(msg.sender, repayAmount);
    }

    function withdraw(uint256 amount) external {
        require(amount > 0, "zero amount");

        _accrue(msg.sender);
        Position storage p = positions[msg.sender];
        require(p.deposited >= amount, "insufficient collateral");

        p.deposited -= amount;
        require(p.borrowed == 0 || healthFactor(msg.sender) > 1e18, "health factor too low");

        require(IERC20Minimal(collateralToken).transfer(msg.sender, amount), "transfer failed");
        emit Withdraw(msg.sender, amount);
    }

    function liquidate(address user, uint256 repayAmount) external {
        require(repayAmount > 0, "zero amount");

        _accrue(user);
        require(healthFactor(user) < 1e18, "position healthy");

        Position storage p = positions[user];
        uint256 actualRepay = repayAmount > p.borrowed ? p.borrowed : repayAmount;
        require(actualRepay > 0, "no debt");

        require(IERC20Minimal(debtToken).transferFrom(msg.sender, address(this), actualRepay), "transfer failed");
        p.borrowed -= actualRepay;

        uint256 collateralSeized = ((actualRepay * 1e18) / collateralPrice) * (BPS + LIQ_BONUS_BPS) / BPS;
        if (collateralSeized > p.deposited) {
            collateralSeized = p.deposited;
        }
        p.deposited -= collateralSeized;
        require(IERC20Minimal(collateralToken).transfer(msg.sender, collateralSeized), "transfer failed");

        emit Liquidate(msg.sender, user, actualRepay, collateralSeized);
    }

    function accrueInterest(address user) external {
        _accrue(user);
    }

    function borrowedWithInterest(address user) public view returns (uint256) {
        Position memory p = positions[user];
        if (p.borrowed == 0 || p.lastAccrued == 0) {
            return p.borrowed;
        }

        uint256 dt = block.timestamp - p.lastAccrued;
        uint256 interest = (p.borrowed * INTEREST_RATE_PER_SECOND * dt) / 1e18;
        return p.borrowed + interest;
    }

    function collateralValue(address user) public view returns (uint256) {
        Position memory p = positions[user];
        return (p.deposited * collateralPrice) / 1e18;
    }

    function availableBorrow(address user) public view returns (uint256) {
        uint256 maxBorrow = (collateralValue(user) * MAX_LTV_BPS) / BPS;
        uint256 debt = borrowedWithInterest(user);
        if (debt >= maxBorrow) {
            return 0;
        }
        return maxBorrow - debt;
    }

    function healthFactor(address user) public view returns (uint256) {
        uint256 debt = borrowedWithInterest(user);
        if (debt == 0) {
            return type(uint256).max;
        }

        uint256 adjustedCollateral = (collateralValue(user) * LIQ_THRESHOLD_BPS) / BPS;
        return (adjustedCollateral * 1e18) / debt;
    }

    function _accrue(address user) internal {
        Position storage p = positions[user];

        if (p.lastAccrued == 0) {
            p.lastAccrued = block.timestamp;
            return;
        }
        if (p.borrowed > 0) {
            uint256 dt = block.timestamp - p.lastAccrued;
            uint256 interest = (p.borrowed * INTEREST_RATE_PER_SECOND * dt) / 1e18;
            p.borrowed += interest;
        }
        p.lastAccrued = block.timestamp;
    }
}
