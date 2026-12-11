# DeFi Smart Contracts Lab — AMM and Lending Pool (Foundry)

Two core DeFi building blocks implemented from scratch in Solidity and tested with **Foundry**, including tests that run against a fork of Ethereum mainnet. Developed as a university blockchain course assignment.

## Contracts (`src/`)

### `AMM.sol` — constant-product automated market maker
- Two-token pool with `addLiquidity`, `removeLiquidity` and `swap`
- Uniswap-V2-style pricing `x · y = k` with a **0.3% fee** (`amountIn * 997 / 1000`)
- Slippage protection through a `minAmountOut` argument
- Liquidity shares are minted and burned as an ERC-20 (`LPToken.sol`) that only the AMM can control

### `LendingPool.sol` — over-collateralised lending
- `deposit` collateral, `borrow`, `repay`, `withdraw`
- **75% max loan-to-value**, **80% liquidation threshold**, **5% liquidation bonus**
- Per-second interest accrual on debt
- `liquidate` for under-collateralised positions, `healthFactor` view helper
- Collateral price is set by the owner (a stand-in for a price oracle)

### Tokens
`SimpleERC20`, `MyToken`, `TokenA`, `TokenB` — minimal ERC-20 implementations used by the pools and tests.

## Tests (`test/`)

48 test functions in total:

| File | Covers |
|---|---|
| `AMM.t.sol` | liquidity provision, swaps, pricing, slippage and edge cases |
| `LendingPool.t.sol` | borrowing limits, repayment, interest, liquidation |
| `MyToken.t.sol` | ERC-20 behaviour |
| `ForkTesting.t.sol` | **mainnet fork tests** — reads real USDC supply and simulates a Uniswap V2 swap with `vm.createSelectFork` |

Short write-ups of the approach are in the `Task*.md` files (fork testing, workflow diagram, CI/CD).

## CI (`.github/workflows/test.yml`)

On every push / pull request: build → `forge test` → gas report uploaded as an artifact → **Slither** static analysis.

## Run it

```bash
# install Foundry: https://book.getfoundry.sh/getting-started/installation
forge build
forge test -vv

# fork tests need an Ethereum RPC URL
export MAINNET_RPC_URL=<your-rpc-url>
forge test --match-path test/ForkTesting.t.sol -vv
```

## Tech stack

Solidity 0.8.20 · Foundry (forge) · Slither · GitHub Actions

## Disclaimer

Educational code, not audited, not for production use.
