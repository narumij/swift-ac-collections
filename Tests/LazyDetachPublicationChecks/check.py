#!/usr/bin/env python3
"""arm64の抽出コードを検査する。未知の命令列は合格にせず、再確認を求める。"""
import argparse
import pathlib
import platform
import re
import shutil
import subprocess
import tempfile


def function(assembly, name):
    for block in assembly.split('; -- End function'):
        if re.search(r'^_\$s[^\n]*' + name + r'[^\n]*:', block, re.M):
            return block.split('; %bb.0:', 1)[1]
    raise AssertionError(f'{name}: 関数本体が見つからない')


def check_publication(assembly):
    body = function(assembly, 'createLocked')
    # allocObjectの戻り値を初期化し、バリア後に同じ参照を公開する。
    # 未対応のコード生成は、誤りと断定せず手動確認が必要な差分として止める。
    assert re.search(
        r'bl\s+_swift_allocObject\s*\n'
        r'\s*strb\s+wzr,\s*\[x0, #16\][^\n]*\n'
        r'\s*dmb\s+ish\s*\n'
        r'\s*str\s+x0,\s*\[x\d+\]', body
    ), '初期化 → dmb ish → 参照公開の列を再確認してください'


def check_read(assembly):
    body = function(assembly, 'readInitialized')
    # warm/cold両経路で同じレジスタをロードし、合流後のldrbの基点に使う。
    # レジスタ番号・ラベル番号自体は固定しない。
    assert re.search(
        r'ldr\s+(x\d+),\s*\[x0\][^\n]*\n'
        r'\s*cbnz\s+\1,\s*(\w+)[^\n]*\n'
        r';[^\n]*\n'
        r'\s*mov\s+x20,\s*x0[^\n]*\n'
        r'\s*bl\s+[^\n]*createLocked[^\n]*\n'
        r'\s*ldr\s+\1,\s*\[x20\][^\n]*\n'
        r'\s*cbz\s+\1,[^\n]*\n'
        r'\2:\s*\n'
        r'\s*ldrb\s+w\d+,\s*\[\1, #16\]', body
    ), '参照取得 → 実際のBool読取りのアドレス依存を再確認してください'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--rounds', type=int, default=10000)
    parser.add_argument('--runs', type=int, default=3)
    parser.add_argument('--diagnostics-dir', type=pathlib.Path)
    args = parser.parse_args()
    if args.diagnostics_dir:
        args.diagnostics_dir.mkdir(parents=True, exist_ok=True)
    if args.rounds < 1 or args.runs < 1:
        parser.error('roundsとrunsは1以上')
    if platform.system() != 'Darwin' or platform.machine() != 'arm64':
        parser.error('現在の自動命令検査はmacOS arm64用です')
    source = pathlib.Path(__file__).with_name('PublicationProbe.swift')
    subprocess.run(['swiftc', '--version'], check=True)
    with tempfile.TemporaryDirectory(prefix='lazy-detach-check-') as tmp:
        root = pathlib.Path(tmp)
        flags = ['swiftc', '-swift-version', '6', '-O', '-parse-as-library',
                 '-module-name', 'PublicationProbe', '-module-cache-path', str(root / 'cache')]
        asm = root / 'probe.s'
        subprocess.run(flags + ['-emit-assembly', str(source), '-o', str(asm)], check=True)
        if args.diagnostics_dir:
            shutil.copy2(asm, args.diagnostics_dir / 'probe.s')
        assembly = asm.read_text()
        check_publication(assembly)
        check_read(assembly)
        # 検査器自身の対照。バリアを除いた生成物を合格にしていないこと。
        subprocess.run(flags + ['-D', 'OMIT_PUBLICATION_FENCE', '-emit-assembly',
                                str(source), '-o', str(asm)], check=True)
        if args.diagnostics_dir:
            shutil.copy2(asm, args.diagnostics_dir / 'probe-no-fence.s')
        try:
            check_publication(asm.read_text())
        except AssertionError:
            pass
        else:
            raise AssertionError('fenceなしの対照を検査器が誤って受け入れた')
        # 読取りの基点を変えた命令列も受け入れないこと。
        broken = re.sub(r'(ldrb\s+w\d+,\s*)\[x\d+, #16\]', r'\1[xzr, #16]', assembly)
        try:
            check_read(broken)
        except AssertionError:
            pass
        else:
            raise AssertionError('依存を除いた対照を検査器が誤って受け入れた')
        print('PASS: 公開順序・依存読取り・検査器の負の対照', flush=True)
        binary = root / 'probe'
        subprocess.run(flags + [str(source), '-o', str(binary)], check=True)
        for _ in range(args.runs):
            subprocess.run([str(binary), str(args.rounds)], check=True, timeout=60)
        print('PASS: 初回公開の競合試験（有限の実行結果）')


if __name__ == '__main__':
    main()
