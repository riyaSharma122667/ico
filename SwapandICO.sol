//SPDX-License-Identifier:MIT
pragma solidity 0.8.30;

interface IERC20{
    function transferFrom(address from, address to, uint amount) external returns (bool);
    function transfer(address to, uint amount) external returns (bool);
    function balanceOf(address account) external  view returns (uint256);
  }
 contract ICOandSwaptoken{
   
    event Swap(address indexed user, uint amount, uint amountReceived);
    event ICOBuy(address indexed buyer, uint round, uint tokenAmount);
    event FundsWithdrawn(address indexed owner, uint tokenFunds, uint usdtFunds, uint bnbFunds );

    address public owner;   

    IERC20 public token;
    IERC20 public USDT;
    uint public currentRound;
    uint public roundStartTime;
    bool public icoActive;


    uint constant ROUND_TIME = 3 hours;
    uint256 public constant price = 1000;
    uint256 public feePercent = 5;
    uint256 public totalTokenFunds;
    uint256 public totalUSDTFunds;
    uint256 public totalBNBFunds;

    uint[4] public roundTokens = [
    50000 ether,
    75000 ether,
    100000 ether,
    125000 ether
];

uint[4] public roundPrice = [
    0.01 ether,
    0.10 ether,
    0.50 ether,
    0.85 ether
];

    bool public whitelistOnly;
    bool public paused;

    mapping(address => bool)public whitelist; 
    mapping(address => bool)public blacklist;
    mapping(uint => mapping(address => bool)) public purchased;


    modifier onlyOwner(){
        require(msg.sender == owner, "ONLY OWNER CAN ACCESS");
        _;
    }
    modifier allowed(){
        require(!blacklist[msg.sender], "Blacklisted");
        require(!paused , "Paused");
        if (whitelistOnly){
            require(whitelist[msg.sender], "Not whitelisted");
        }
        _;
    }
        function swaptokentoUSDT(uint256 amount) external allowed returns (bool) {
       uint256 fee =(amount * feePercent)/1000;
       uint256 finalAmount = amount - fee;
       totalTokenFunds += fee;
     token.transferFrom(msg.sender , address(this) , amount );
        USDT.transfer(msg.sender , finalAmount);
          emit Swap(msg.sender,  amount, finalAmount);
        return true;
    }
      function swapUSDTtotoken(uint256 amount) external allowed  returns (bool) {
        uint256 fee =(amount * feePercent)/1000;
       uint256 finalAmount = amount - fee;
       totalUSDTFunds += fee;
        USDT.transferFrom(msg.sender , address(this) , amount );
        token.transfer(msg.sender , finalAmount);
              emit Swap(msg.sender , amount, finalAmount);
        return true; 
    }
    function swapBNBtoUSDT() external allowed payable{
        require(msg.value > 0 , "YOU NEED TO SEND BNB");
        uint256 USDTrequired = msg.value * price;
        uint256 fee = (USDTrequired * feePercent)/1000;
        uint256 finalAmount = USDTrequired - fee;
        totalBNBFunds += fee;
        USDT.transfer(msg.sender , finalAmount);
        emit Swap(msg.sender, msg.value, finalAmount);
    }
    function swapUSDTtoBNB(uint256 amount) external allowed returns (bool) {
       require(amount > 0 , "YOU NEED TO SEND USDT");
        USDT.transferFrom(msg.sender , address(this) , amount );
        uint256 BNBrequired = amount / price;
        uint256 fee = (BNBrequired * feePercent)/1000;
        uint256 finalAmount = BNBrequired - fee;
        totalUSDTFunds += fee;
        payable(msg.sender).transfer(finalAmount);
        emit Swap(msg.sender ,  amount, finalAmount);
        return true;
    } 
function swaptokentoBNB(uint256 amount) external allowed {
    require(amount > 0, "Invalid amount");
    token.transferFrom(msg.sender, address(this), amount);
    uint256 BNBrequired = amount / price;
    uint256 fee = (BNBrequired * feePercent) / 1000;
    uint256 finalAmount = BNBrequired - fee;
    totalTokenFunds += fee;
    emit Swap(msg.sender,  amount, finalAmount);
    payable(msg.sender).transfer(finalAmount);
}

function swapBNBtotoken() external payable allowed {
    require(msg.value > 0, "Send BNB");
     uint256 tokenAmount = msg.value * price;
    uint256 fee = (tokenAmount * feePercent) / 1000;
    uint256 finalAmount = tokenAmount - fee;
     totalBNBFunds += fee;
    token.transfer(msg.sender, finalAmount);
    emit Swap(msg.sender, msg.value, finalAmount);
}

    constructor (address _token , address _USDT){
        owner = msg.sender;
        token = IERC20 (_token) ;
        USDT = IERC20 (_USDT);
}
    function startICO() external onlyOwner {
    icoActive = true;
    currentRound = 0;
    roundStartTime = block.timestamp;
}
    function buyICO(uint tokenAmount) external  allowed {
    require(icoActive, "ICO not active");
    require(currentRound < 4, "ICO ended");

    if (block.timestamp >= roundStartTime + ROUND_TIME && currentRound < 3) {
        currentRound++;
        roundStartTime = block.timestamp;
    }
    require(!purchased[currentRound][msg.sender], "Already PURCHASED");
    purchased[currentRound][msg.sender] = true;

      require(tokenAmount <= roundTokens[currentRound], "Not enough tokens");

    uint cost = (tokenAmount * roundPrice[currentRound]) / 1 ether;
    USDT.transferFrom(msg.sender, address(this), cost);
    token.transfer(msg.sender, tokenAmount);
    roundTokens[currentRound] -= tokenAmount;
    emit ICOBuy(msg.sender, currentRound, tokenAmount);


     if (roundTokens[currentRound] == 0 && currentRound < 3) {
    currentRound++;
    roundStartTime = block.timestamp;
     }
    if (currentRound >= 3 && roundTokens[currentRound] == 0) {
    icoActive = false;
     }
    }
     function getblacklists(address account)public view returns (bool){
        return blacklist[account];
    }
    function removewhitelist(address account)public onlyOwner{
        whitelist[account]=false;
    }
    function setwhitelists(address user , bool enabled )external onlyOwner{
        whitelist[user] = enabled;
    }
    function setblacklist(address user , bool enabled)external onlyOwner{
        blacklist[user] = enabled;
    }
     function removeblacklist(address account)public onlyOwner{
        blacklist[account]=false;
    }
    function enablewhitelist(bool enabled) external onlyOwner{
        whitelistOnly=enabled;
    }
    function pauseICO(bool enabled) external onlyOwner{
        paused=enabled;
    }
    function withdrawtoken()external onlyOwner{
        uint256 amount = token.balanceOf(address(this));
        token.transfer(owner , amount);
    }
    function withdrawBNB() external onlyOwner{
        payable(owner).transfer(address(this).balance);
       
    }
      function withdrawUSDT() external onlyOwner{
        uint256 amount = USDT.balanceOf(address(this));
        USDT.transfer(owner , amount);
      }
    receive()external payable{}

    function withdrawFees() external onlyOwner {
    uint256 tokenFee = totalTokenFunds;
    uint256 usdtFee = totalUSDTFunds;
    uint256 bnbFee = totalBNBFunds;

    totalTokenFunds= 0;
    totalUSDTFunds = 0;
    totalBNBFunds = 0;

    if (tokenFee > 0) token.transfer(owner, tokenFee);
    if (usdtFee > 0) USDT.transfer(owner, usdtFee);
    if (bnbFee > 0) payable(owner).transfer(bnbFee);

    emit FundsWithdrawn(owner, tokenFee, usdtFee , bnbFee);
    }
  }
    
