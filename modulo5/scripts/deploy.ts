import { ethers } from "hardhat";

async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("Deploying contracts with account:", deployer.address);

  // Deploy DappToken
  const DappToken = await ethers.getContractFactory("DappToken");
  const dappToken = await DappToken.deploy(deployer.address);
  await dappToken.waitForDeployment();
  const dappTokenAddress = await dappToken.getAddress();

  // Deploy LPToken
  const LPToken = await ethers.getContractFactory("LPToken");
  const lpToken = await LPToken.deploy(deployer.address);
  await lpToken.waitForDeployment();
  const lpTokenAddress = await lpToken.getAddress();

  // Deploy TokenFarm
  const TokenFarm = await ethers.getContractFactory("TokenFarm");
  const tokenFarm = await TokenFarm.deploy(dappTokenAddress, lpTokenAddress);
  await tokenFarm.waitForDeployment();
  const tokenFarmAddress = await tokenFarm.getAddress();

  // Logs
  console.log("DappToken deployed to:", dappTokenAddress);
  console.log("LPToken deployed to:", lpTokenAddress);
  console.log("TokenFarm deployed to:", tokenFarmAddress);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
