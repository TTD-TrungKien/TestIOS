<#
  Tạo chứng chỉ ký app iOS trên Windows (không cần Mac). Mọi file nằm trong thư mục .\signing (đã .gitignore).

  Bước 1:  .\scripts\tao-chung-chi.ps1 csr -Email you@example.com -Name "Ten Ban"
           -> tạo signing\ios.key + signing\ios.csr  => upload ios.csr lên developer.apple.com

  Bước 2:  .\scripts\tao-chung-chi.ps1 p12 -CerFile "$HOME\Downloads\distribution.cer" -Password "matkhau"
           -> tạo signing\ios.p12 + signing\IOS_P12_BASE64.txt

  Bước 3:  .\scripts\tao-chung-chi.ps1 profile -ProfileFile "$HOME\Downloads\TestIOS_AppStore.mobileprovision"
           -> tạo signing\IOS_PROFILE_BASE64.txt
#>
param(
	[Parameter(Mandatory)][ValidateSet('csr', 'p12', 'profile')][string]$Step,
	[string]$Email,
	[string]$Name,
	[string]$CerFile,
	[string]$Password,
	[string]$ProfileFile
)

$ErrorActionPreference = 'Stop'
$openssl = 'C:\Program Files\Git\usr\bin\openssl.exe'
if (-not (Test-Path $openssl)) { $openssl = 'openssl' }

$dir = Join-Path (Split-Path $PSScriptRoot -Parent) 'signing'
New-Item -ItemType Directory -Force $dir | Out-Null
$key = Join-Path $dir 'ios.key'

function Save-Base64([string]$src, [string]$dst) {
	[Convert]::ToBase64String([IO.File]::ReadAllBytes($src)) | Set-Content -NoNewline -Encoding ascii $dst
	Write-Host "Đã ghi $dst (copy nội dung file này vào GitHub Secret)" -ForegroundColor Green
}

switch ($Step) {
	'csr' {
		if (-not $Email -or -not $Name) { throw 'Cần -Email và -Name' }
		if (Test-Path $key) { throw "$key đã tồn tại - xoá đi nếu muốn tạo lại" }
		& $openssl genrsa -out $key 2048
		& $openssl req -new -key $key -out (Join-Path $dir 'ios.csr') -subj "/emailAddress=$Email/CN=$Name/C=VN"
		Write-Host "Đã tạo $dir\ios.csr -> upload lên developer.apple.com (Certificates > + > Apple Distribution)" -ForegroundColor Green
	}
	'p12' {
		if (-not $CerFile -or -not $Password) { throw 'Cần -CerFile và -Password' }
		$pem = Join-Path $dir 'ios.pem'
		$p12 = Join-Path $dir 'ios.p12'
		& $openssl x509 -inform DER -in $CerFile -out $pem
		# -legacy: keychain của macOS chưa đọc được thuật toán mặc định của OpenSSL 3
		& $openssl pkcs12 -export -legacy -inkey $key -in $pem -out $p12 -passout "pass:$Password"
		Save-Base64 $p12 (Join-Path $dir 'IOS_P12_BASE64.txt')
	}
	'profile' {
		if (-not $ProfileFile) { throw 'Cần -ProfileFile' }
		Save-Base64 $ProfileFile (Join-Path $dir 'IOS_PROFILE_BASE64.txt')
	}
}
