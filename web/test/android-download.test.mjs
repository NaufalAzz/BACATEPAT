import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {config} from '../tool/build.mjs';
import {androidDownloadPage} from '../src/android-download.js';
import {qrSvg} from '../tool/qr-svg.mjs';

const metadata={ANDROID_RELEASE_URL:'https://github.com/owner/release-assets/releases/download/v1.0.0/bacatepat-1.0.0.apk',ANDROID_RELEASE_FILENAME:'bacatepat-1.0.0.apk',ANDROID_RELEASE_VERSION:'1.0.0+1',ANDROID_RELEASE_ABI:'universal',ANDROID_RELEASE_SIZE_BYTES:'43211234',ANDROID_RELEASE_SHA256:'a'.repeat(64),ANDROID_RELEASE_APPROVED:'true'};

test('unapproved APK has honest state and no download link',()=>{
  const html=androidDownloadPage(config({}).androidRelease);
  assert.match(html,/Unduhan Android sedang disiapkan/);
  assert.doesNotMatch(html,/href="https:\/\/github\.com/);
  assert.match(html,/Belajar Membaca, Kapan Saja!/);
  assert.match(html,/android-app-screen\.webp/);
  assert.match(html,/android-download-qr\.svg/);
  assert.match(html,/01[\s\S]*Unduh aplikasi[\s\S]*02[\s\S]*Buka file APK[\s\S]*03[\s\S]*Instal dan mulai belajar/);
});

test('only complete versioned GitHub release metadata creates download link',()=>{
  const release=config(metadata).androidRelease;
  assert.equal(release.available,true);
  const html=androidDownloadPage(release);
  assert.match(html,/bacatepat-1\.0\.0\.apk/);
  assert.match(html,/SHA-256/);
  assert.match(html,/<details class="android-download-technical">/);
  assert.match(html,/rel="noopener noreferrer"/);
  assert.match(html,/Versi 1\.0\.0\+1/);
  assert.equal(config({...metadata,ANDROID_RELEASE_APPROVED:'false'}).androidRelease.available,false);
  for(const invalid of [
    {ANDROID_RELEASE_URL:'http://github.com/owner/release-assets/releases/download/v1.0.0/bacatepat-1.0.0.apk'},
    {ANDROID_RELEASE_URL:'https://evil.example/app.apk'},
    {ANDROID_RELEASE_URL:'https://github.com/owner/release-assets/releases/download/v1.0.0/other.apk'},
    {ANDROID_RELEASE_SHA256:''},
    {ANDROID_RELEASE_SIZE_BYTES:'0'},
    {ANDROID_RELEASE_ABI:'unknown'},
  ])assert.throws(()=>config({...metadata,...invalid}));
});

test('approved ARM64 is primary and ARMv7 remains a secondary release option',()=>{
  const assets={
    ANDROID_RELEASE_VERSION:'1.0.0+1',
    ANDROID_RELEASE_ARM64_URL:'https://github.com/owner/repo/releases/download/v1.0.0/bacatepat-1.0.0-arm64-v8a.apk',
    ANDROID_RELEASE_ARM64_FILENAME:'bacatepat-1.0.0-arm64-v8a.apk',
    ANDROID_RELEASE_ARM64_SIZE_BYTES:'26572070',
    ANDROID_RELEASE_ARM64_SHA256:'0'.repeat(64),
    ANDROID_RELEASE_ARMV7_URL:'https://github.com/owner/repo/releases/download/v1.0.0/bacatepat-1.0.0-armeabi-v7a.apk',
    ANDROID_RELEASE_ARMV7_FILENAME:'bacatepat-1.0.0-armeabi-v7a.apk',
    ANDROID_RELEASE_ARMV7_SIZE_BYTES:'24308464',
    ANDROID_RELEASE_ARMV7_SHA256:'1'.repeat(64),
    ANDROID_RELEASE_APPROVED:'false',
  };
  const pending=androidDownloadPage(config(assets).androidRelease);
  assert.match(pending,/Unduhan Android sedang disiapkan/);
  assert.doesNotMatch(pending,/href="https:\/\/github\.com/);
  const release=config({...assets,ANDROID_RELEASE_APPROVED:'true'}).androidRelease;
  const html=androidDownloadPage(release);
  assert.equal(release.releases.length,2);
  assert.match(html,/ARM64 · Disarankan/);
  assert.match(html,/Versi untuk perangkat 32-bit/);
  assert.ok(html.indexOf('Unduh untuk Android')<html.indexOf('Versi untuk perangkat 32-bit'));
  assert.match(html,/SHA-256/);
});

test('local QR asset encodes the canonical download destination',()=>{
  const svg=qrSvg('https://bacatepat.web.id/unduh/android');
  assert.match(svg,/aria-label="Kode QR menuju https:\/\/bacatepat\.web\.id\/unduh\/android"/);
  assert.match(svg,/viewBox="0 0 37 37"/);
  assert.ok((svg.match(/M\d+ \d+h1v1h-1z/g)||[]).length>300);
});

test('login and public download route are wired without changing demo login',()=>{
  const app=readFileSync(new URL('../src/app.js',import.meta.url),'utf8');
  assert.match(app,/routes=\['\/'\,'\/unduh\/android'/);
  assert.match(app,/androidDownloadPage\(cfg\.androidRelease,cfg\.siteUrl\)/);
  assert.match(app,/Unduh aplikasi Android/);
  assert.match(app,/mountDemoLogin/);
});
