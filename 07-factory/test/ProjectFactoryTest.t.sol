// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/ProjectFactory.sol";

contract ProjectFactoryTest is Test {
    ProjectFactory public factory;
    address public alice = address(0xA11CE);

    function setUp() public {
        factory = new ProjectFactory();
    }

    function _createProject() internal returns (address token, address nft, address market) {
        ProjectFactory.ProjectConfig memory config = ProjectFactory.ProjectConfig({
            tokenName: "TestToken",
            tokenSymbol: "TTK",
            tokenSupply: 1000000,
            tokenDecimals: 18,
            nftName: "TestNFT",
            nftSymbol: "TNFT",
            nftMaxSupply: 100,
            startTokenId: 0,
            nftPrice: 5
        });
        (uint256 projectId, address tokenAddr, address nftAddr, address marketAddr) = factory.createProject(config);
        assertEq(projectId, 0);
        return (tokenAddr, nftAddr, marketAddr);
    }

    function testCreateProject() public {
        (address token, address nft, address market) = _createProject();
        assertEq(factory.getProjectCount(), 1);
        assertEq(DynamicToken(token).name(), "TestToken");
        assertEq(DynamicToken(token).symbol(), "TTK");
        assertEq(DynamicToken(token).decimals(), uint8(18));
        assertEq(DynamicToken(token).balanceOf(address(this)), 1000000 * 10**18);
        assertEq(DynamicNFT(nft).name(), "TestNFT");
        assertEq(DynamicNFT(nft).maxSupply(), 100);
        assertEq(DynamicMarket(market).price(), 5 * 10**18);
    }

    function testBuyNFTFromFactoryProject() public {
        (address token, address nft, address market) = _createProject();
        DynamicToken(token).transfer(alice, 100 * 10**18);
        vm.prank(alice);
        DynamicToken(token).approve(market, 5 * 10**18);
        vm.prank(alice);
        DynamicMarket(market).buyNFT();
        assertEq(DynamicNFT(nft).ownerOf(0), alice);
        assertEq(DynamicToken(token).balanceOf(market), 5 * 10**18);
    }

    function testSecondProject() public {
        _createProject();
        ProjectFactory.ProjectConfig memory config = ProjectFactory.ProjectConfig({
            tokenName: "Second",
            tokenSymbol: "SEC",
            tokenSupply: 500,
            tokenDecimals: 6,
            nftName: "SecondNFT",
            nftSymbol: "SNFT",
            nftMaxSupply: 10,
            startTokenId: 100,
            nftPrice: 10
        });
        (uint256 projectId,,,) = factory.createProject(config);
        assertEq(projectId, 1);
        assertEq(factory.getProjectCount(), 2);
    }
}
