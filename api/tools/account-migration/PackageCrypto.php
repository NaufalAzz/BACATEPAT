<?php

declare(strict_types=1);

namespace Bacatepat\AccountMigration;

use RuntimeException;

final class PackageCrypto
{
    private const MAGIC = 'BCTMIG1';
    private const ITERATIONS = 310000;

    public static function encrypt(string $plain, string $passphrase): string
    {
        if (strlen($passphrase) < 24) throw new RuntimeException('Kunci paket lokal minimal 24 karakter.');
        $salt = random_bytes(16); $nonce = random_bytes(12); $key = hash_pbkdf2('sha256',$passphrase,$salt,self::ITERATIONS,32,true);
        $tag = ''; $cipher = openssl_encrypt(gzencode($plain, 6), 'aes-256-gcm', $key, OPENSSL_RAW_DATA, $nonce, $tag, self::MAGIC, 16);
        if ($cipher === false || strlen($tag) !== 16) throw new RuntimeException('Enkripsi paket gagal.');
        return self::MAGIC.$salt.$nonce.$tag.$cipher;
    }

    public static function decrypt(string $packed, string $passphrase): string
    {
        if (strlen($packed) < 51 || substr($packed,0,7)!==self::MAGIC) throw new RuntimeException('File paket terenkripsi tidak valid.');
        $salt=substr($packed,7,16);$nonce=substr($packed,23,12);$tag=substr($packed,35,16);$cipher=substr($packed,51);
        $key=hash_pbkdf2('sha256',$passphrase,$salt,self::ITERATIONS,32,true);
        $compressed=openssl_decrypt($cipher,'aes-256-gcm',$key,OPENSSL_RAW_DATA,$nonce,$tag,self::MAGIC);
        if ($compressed===false) throw new RuntimeException('Kunci paket salah atau integritas file gagal.');
        $plain=gzdecode($compressed);
        if ($plain===false) throw new RuntimeException('Data paket rusak.');
        return $plain;
    }
}
