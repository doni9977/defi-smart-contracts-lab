pragma solidity ^0.8.20;

interface Vm {
    function createSelectFork(string calldata urlOrAlias) external returns (uint256);
    function rollFork(uint256 blockNumber) external;
    function envString(string calldata name) external returns (string memory);
}

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
}

interface IUniswapV2Router02 {
    function swapExactETHForTokens(
        uint256 amountOutMin,
        address[] calldata path,
        address to,
        uint256 deadline
    ) external payable returns (uint256[] memory amounts);
}

contract ForkTestingTask2 {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    address constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;
    address constant WETH = 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2;
    address constant UNISWAP_V2_ROUTER = 0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D;

    function testFork_ReadUsdcTotalSupply() public {
        vm.createSelectFork(vm.envString("MAINNET_RPC_URL"));

        uint256 supply = IERC20(USDC).totalSupply();
        assert(supply > 1_000_000_000 * 1e6);
    }

    function testFork_UniswapV2SwapEthForUsdc() public {
        vm.createSelectFork(vm.envString("MAINNET_RPC_URL"));

        uint256 current = block.number;
        if (current > 1) {
            vm.rollFork(current - 1);
        } else {
            vm.rollFork(current);
        }

        uint256 usdcBefore = IERC20(USDC).balanceOf(address(this));

        address[] memory path = new address[](2);
        path[0] = WETH;
        path[1] = USDC;

        IUniswapV2Router02(UNISWAP_V2_ROUTER).swapExactETHForTokens{value: 0.01 ether}(
            0,
            path,
            address(this),
            block.timestamp + 15 minutes
        );

        uint256 usdcAfter = IERC20(USDC).balanceOf(address(this));
        assert(usdcAfter > usdcBefore);
    }
}
