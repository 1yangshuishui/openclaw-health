#!/usr/bin/env python3
# -*- coding: utf-8 -*-

import os
import codecs

def fix_file_encoding(file_path):
    """修复文件编码为UTF-8 with BOM"""
    try:
        # 尝试以不同编码读取
        encodings = ['utf-8', 'gbk', 'gb2312', 'utf-16', 'utf-8-sig']
        content = None
        original_encoding = None
        
        for enc in encodings:
            try:
                # 二进制读取检测BOM
                with open(file_path, 'rb') as f:
                    raw = f.read()
                
                # 检测BOM
                if raw.startswith(codecs.BOM_UTF8):
                    # 已经是UTF-8 with BOM
                    if enc == 'utf-8-sig':
                        content = raw.decode('utf-8-sig')
                        original_encoding = 'utf-8-sig'
                        break
                else:
                    # 尝试解码
                    with open(file_path, 'r', encoding=enc, errors='ignore') as f:
                        content = f.read()
                    original_encoding = enc
                    break
                    
            except Exception:
                continue
        
        if content is None:
            print(f"  [WARN] Cannot read: {file_path}")
            return False
        
        # 如果已经是UTF-8 with BOM，跳过
        if original_encoding == 'utf-8-sig':
            print(f"  [OK] {file_path}: Already UTF-8 with BOM")
            return True
        
        # 保存为UTF-8 with BOM
        with open(file_path, 'w', encoding='utf-8-sig') as f:
            f.write(content)
        
        print(f"  [FIXED] {file_path}: {original_encoding} -> UTF-8 with BOM")
        return True
        
    except Exception as e:
        print(f"  [ERROR] {file_path}: {e}")
        return False

def main():
    print("Fixing OpenClaw Health project file encoding...")
    
    # 需要修复的文件
    files_to_fix = []
    
    # 递归查找所有脚本文件
    for root, dirs, files in os.walk('.'):
        # 排除.git目录
        dirs[:] = [d for d in dirs if d != '.git']
        
        for file in files:
            if file.endswith(('.ps1', '.bat', '.md', '.txt', '.json', '.yaml', '.yml')):
                full_path = os.path.join(root, file)
                files_to_fix.append(full_path)
    
    print(f"Found {len(files_to_fix)} files to check")
    
    success_count = 0
    for file_path in files_to_fix:
        if fix_file_encoding(file_path):
            success_count += 1
    
    print(f"\nDone: {success_count}/{len(files_to_fix)} files processed")
    
    # 检查主要脚本文件
    print("\nChecking main scripts:")
    main_scripts = [
        "restart-tools/crayfish-healer.ps1",
        "doctor-skill/scripts/doctor.ps1",
        "doctor-skill/scripts/repair.ps1",
        "doctor-skill/scripts/restart.ps1",
        "README.md",
        "doctor-skill/SKILL.md"
    ]
    
    for script in main_scripts:
        if os.path.exists(script):
            with open(script, 'rb') as f:
                first_bytes = f.read(3)
                if first_bytes == codecs.BOM_UTF8:
                    print(f"  {script}: ✓ UTF-8 with BOM")
                else:
                    print(f"  {script}: ✗ No BOM")

if __name__ == "__main__":
    main()