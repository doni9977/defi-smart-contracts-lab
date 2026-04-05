# Task 2: Fork Testing Against Mainnet

## What Is Implemented

- Fork test that reads USDC total supply from real mainnet USDC contract:
  - [test/ForkTesting.t.sol](test/ForkTesting.t.sol)
  - `testFork_ReadUsdcTotalSupply()`
- Fork test that simulates a Uniswap V2 swap using real router contract:
  - [test/ForkTesting.t.sol](test/ForkTesting.t.sol)
  - `testFork_UniswapV2SwapEthForUsdc()`

## How vm.createSelectFork Works

`vm.createSelectFork(rpcUrl)` creates a local fork of a real chain state (here: Ethereum mainnet) from the RPC endpoint and immediately selects that fork as active.

In practice, this gives two key benefits:

- You can call real deployed contracts at their real addresses.
- Tests are deterministic and cheap because all actions happen locally.

In this task, it is used to read USDC data and interact with Uniswap V2 router exactly as on mainnet, but without spending real funds.

## How vm.rollFork Works

`vm.rollFork(blockNumber)` moves the active fork to another block height. It is useful when you want to:

- Reproduce behavior tied to a specific block.
- Simulate time/state changes between blocks.
- Validate that logic still works after chain progression.

In this task, `vm.rollFork(block.number + 1)` is used in swap test to explicitly demonstrate block progression on a fork.

## Benefits of Fork Testing

- Realism: you test against real protocol contracts and live on-chain state.
- Better confidence: catches integration issues that mocks often hide.
- Fast local iteration: no deployment needed for every external dependency.
- Reproducibility: can pin exact blocks for stable results.

## Limitations of Fork Testing

- Depends on RPC quality and availability.
- Mainnet state can change if block is not pinned.
- Some tests can become heavy/slower than pure unit tests.
- Not a full replacement for unit tests: local logic should still be tested in isolation.

## Run Commands

Set RPC once in terminal:

```bash
export MAINNET_RPC_URL="https://eth-mainnet.g.alchemy.com/v2/YOUR_KEY"
```

Run only fork tests:

```bash
forge test --match-path test/ForkTesting.t.sol -vv
```
