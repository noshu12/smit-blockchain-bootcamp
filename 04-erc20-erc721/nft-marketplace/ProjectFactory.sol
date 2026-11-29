// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

// 1. Dynamic Token - naam, symbol, supply, decimals sab user se
contract DynamicToken is ERC20 {
    uint8 private _decimals;

    constructor(
        string memory name_,
        string memory symbol_,
        uint256 supply_,
        uint8 decimals_,
        address to_
    ) ERC20(name_, symbol_) {
        _decimals = decimals_;
        _mint(to_, supply_ * 10 ** decimals_);
    }

    function decimals() public view override returns (uint8) {
        return _decimals;
    }
}

// 2. Dynamic NFT - collection naam, max supply, start tokenId sab user se
contract DynamicNFT is ERC721, Ownable {
    uint256 public maxSupply;
    uint256 public totalMinted;
    uint256 private _nextTokenId;

    constructor(
        string memory name_,
        string memory symbol_,
        uint256 maxSupply_,
        uint256 startTokenId_
    ) ERC721(name_, symbol_) Ownable(msg.sender) {
        maxSupply = maxSupply_;
        _nextTokenId = startTokenId_;
    }

    function mint(address to) public onlyOwner returns (uint256) {
        require(totalMinted < maxSupply, "Collection full");
        uint256 tokenId = _nextTokenId;
        _nextTokenId++;
        totalMinted++;
        _safeMint(to, tokenId);
        return tokenId;
    }
}

interface IDynamicNFT {
    function mint(address to) external returns (uint256);
}

// 3. Dynamic Market - price user se, fixed 5 nahi hai
contract DynamicMarket {
    IERC20 public token;
    IDynamicNFT public nft;
    uint256 public price;
    address public owner;

    constructor(
        address token_,
        address nft_,
        uint256 priceWhole_,
        uint8 decimals_,
        address owner_
    ) {
        token = IERC20(token_);
        nft = IDynamicNFT(nft_);
        price = priceWhole_ * (10 ** decimals_);
        owner = owner_;
    }

    function buyNFT() public {
        require(token.transferFrom(msg.sender, address(this), price), "Payment failed");
        nft.mint(msg.sender);
    }

    function withdrawTokens() public {
        require(msg.sender == owner, "Not owner");
        uint256 bal = token.balanceOf(address(this));
        require(token.transfer(owner, bal), "Withdraw failed");
    }
}

// 4. Factory - 1 array se teeno bana dega
contract ProjectFactory {
    struct ProjectConfig {
        string tokenName;
        string tokenSymbol;
        uint256 tokenSupply;
        uint8 tokenDecimals;
        string nftName;
        string nftSymbol;
        uint256 nftMaxSupply;
        uint256 startTokenId;
        uint256 nftPrice;
    }

    struct Project {
        address token;
        address nft;
        address market;
        address creator;
        uint256 price;
        uint256 nftMaxSupply;
    }

    Project[] public projects;

    event ProjectCreated(
        uint256 indexed projectId,
        address indexed creator,
        address token,
        address nft,
        address market,
        uint256 price
    );

    function createProject(ProjectConfig memory config)
        public
        returns (uint256 projectId, address token, address nft, address market)
    {
        DynamicToken tokenContract = new DynamicToken(
            config.tokenName,
            config.tokenSymbol,
            config.tokenSupply,
            config.tokenDecimals,
            msg.sender
        );

        DynamicNFT nftContract = new DynamicNFT(
            config.nftName,
            config.nftSymbol,
            config.nftMaxSupply,
            config.startTokenId
        );

        DynamicMarket marketContract = new DynamicMarket(
            address(tokenContract),
            address(nftContract),
            config.nftPrice,
            config.tokenDecimals,
            msg.sender
        );

        nftContract.transferOwnership(address(marketContract));

        projects.push(
            Project({
                token: address(tokenContract),
                nft: address(nftContract),
                market: address(marketContract),
                creator: msg.sender,
                price: marketContract.price(),
                nftMaxSupply: config.nftMaxSupply
            })
        );

        projectId = projects.length - 1;
        token = address(tokenContract);
        nft = address(nftContract);
        market = address(marketContract);

        emit ProjectCreated(projectId, msg.sender, token, nft, market, marketContract.price());
    }

    function getProjectCount() public view returns (uint256) {
        return projects.length;
    }
}
