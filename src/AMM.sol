pragma solidity ^0.8.20;

import "./LPToken.sol";

interface IERC20Like {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

contract AMM {
    address public immutable tokenA;
    address public immutable tokenB;
    LPToken public immutable lpToken;

    event LiquidityAdded(address indexed provider, uint256 amountA, uint256 amountB, uint256 liquidityMinted);
    event LiquidityRemoved(address indexed provider, uint256 amountA, uint256 amountB, uint256 liquidityBurned);
    event Swap(address indexed user, address indexed tokenIn, uint256 amountIn, address indexed tokenOut, uint256 amountOut);

    constructor(address _tokenA, address _tokenB) {
        require(_tokenA != address(0) && _tokenB != address(0), "zero address");
        require(_tokenA != _tokenB, "same token");
        tokenA = _tokenA;
        tokenB = _tokenB;
        lpToken = new LPToken();
    }

    function getReserves() public view returns (uint256 reserveA, uint256 reserveB) {
        reserveA = IERC20Like(tokenA).balanceOf(address(this));
        reserveB = IERC20Like(tokenB).balanceOf(address(this));
    }

    function addLiquidity(uint256 amountA, uint256 amountB) external returns (uint256 liquidityMinted) {
        require(amountA > 0 && amountB > 0, "zero amount");

        (uint256 reserveA, uint256 reserveB) = getReserves();
        uint256 supply = lpToken.totalSupply();

        if (supply == 0) {
            liquidityMinted = _sqrt(amountA * amountB);
            require(liquidityMinted > 0, "zero liquidity");
        } else {
            require(amountA * reserveB == amountB * reserveA, "not proportional");
            uint256 liquidityA = (amountA * supply) / reserveA;
            uint256 liquidityB = (amountB * supply) / reserveB;
            liquidityMinted = _min(liquidityA, liquidityB);
            require(liquidityMinted > 0, "zero liquidity");
        }

        require(IERC20Like(tokenA).transferFrom(msg.sender, address(this), amountA), "transfer A failed");
        require(IERC20Like(tokenB).transferFrom(msg.sender, address(this), amountB), "transfer B failed");

        lpToken.mint(msg.sender, liquidityMinted);
        emit LiquidityAdded(msg.sender, amountA, amountB, liquidityMinted);
    }

    function removeLiquidity(uint256 liquidity) external returns (uint256 amountA, uint256 amountB) {
        require(liquidity > 0, "zero liquidity");
        uint256 supply = lpToken.totalSupply();
        require(supply > 0, "no liquidity");

        (uint256 reserveA, uint256 reserveB) = getReserves();
        amountA = (liquidity * reserveA) / supply;
        amountB = (liquidity * reserveB) / supply;
        require(amountA > 0 && amountB > 0, "zero output");

        lpToken.burn(msg.sender, liquidity);
        require(IERC20Like(tokenA).transfer(msg.sender, amountA), "transfer A failed");
        require(IERC20Like(tokenB).transfer(msg.sender, amountB), "transfer B failed");

        emit LiquidityRemoved(msg.sender, amountA, amountB, liquidity);
    }

    function getAmountOut(uint256 amountIn, uint256 reserveIn, uint256 reserveOut) public pure returns (uint256 amountOut) {
        require(amountIn > 0, "zero input");
        require(reserveIn > 0 && reserveOut > 0, "bad reserves");
        uint256 amountInWithFee = amountIn * 997;
        amountOut = (reserveOut * amountInWithFee) / (reserveIn * 1000 + amountInWithFee);
    }

    function swap(address tokenIn, uint256 amountIn, uint256 minAmountOut) external returns (uint256 amountOut) {
        require(amountIn > 0, "zero input");
        require(tokenIn == tokenA || tokenIn == tokenB, "invalid token");

        bool isAIn = tokenIn == tokenA;
        address tokenOut = isAIn ? tokenB : tokenA;

        (uint256 reserveA, uint256 reserveB) = getReserves();
        uint256 reserveIn = isAIn ? reserveA : reserveB;
        uint256 reserveOut = isAIn ? reserveB : reserveA;

        amountOut = getAmountOut(amountIn, reserveIn, reserveOut);
        require(amountOut >= minAmountOut, "slippage");

        require(IERC20Like(tokenIn).transferFrom(msg.sender, address(this), amountIn), "transfer in failed");
        require(IERC20Like(tokenOut).transfer(msg.sender, amountOut), "transfer out failed");

        emit Swap(msg.sender, tokenIn, amountIn, tokenOut, amountOut);
    }

    function _min(uint256 a, uint256 b) private pure returns (uint256) {
        return a < b ? a : b;
    }

    function _sqrt(uint256 y) private pure returns (uint256 z) {
        if (y > 3) {
            z = y;
            uint256 x = y / 2 + 1;
            while (x < z) {
                z = x;
                x = (y / x + x) / 2;
            }
        } else if (y != 0) {
            z = 1;
        }
    }
}
