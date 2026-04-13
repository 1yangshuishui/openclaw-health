#!/usr/bin/env python3
# -*- coding: utf-8 -*-

import os
import codecs

def fix_file_encoding(file_path):
    """修复文件编码为UTF-8 with BOM"""
    try:
        # 尝试以不同编码读取
        encodings = ['utf-8', 'gbk', 'gb2312', 'utf-16']
        content = None
        original_encoding = None
        
        for enc in encodings:
            try:
                with open(file_path, 'r', encoding=enc) as f:
                    content = f.read()
                original_encoding = enc
                break
            except UnicodeDecodeError:
                continue
        
        if content is None:
            print(f"  无法读取文件: {file_path}")
            return False
        
        # 保存为UTF-8 with BOM
        with open(file_path, 'w', encoding='utf-8-sig') as f:
            f.write(content)
        
        print(f"  ✓ {file_path}: {original_encoding} -> UTF-8 with BOM")
        return True
        
    except Exception as e:
        print(f"  ✗ {file_path}: 错误 - {e}")
        return False

def main():
    print("修复OpenClaw Health项目文件编码...")
    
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
    
    print(f"找到 {len(files_to_fix)} 个文件需要修复编码")
    
    success_count = 0
    for file_path in files_to_fix:
        if fix_file_encoding(file_path):
            success_count += 1
    
    print(f"\n修复完成: {success_count}/{len(files_to_fix)} 个文件")
    
    # 特别处理小龙虾脚本，确保正确的文件名
    restart_tools_dir = "./restart-tools"
    if os.path.exists(restart_tools_dir):
        print("\n检查重启工具文件...")
        for file in os.listdir(restart_tools_dir):
            if "小龙虾" in file or "С��Ϻ" in file:
                old_path = os.path.join(restart_tools_dir, file)
                # 生成英文文件名
                if file.endswith('.ps1'):
                    new_name = 'crayfish-healer.ps1'
                elif '运行' in file or '����' in file:
                    new_name = 'run-crayfish-healer.bat'
                elif '重启' in file or '����' in file:
                    new_name = 'crayfish-restart.bat'
                else:
                    new_name = 'crayfish-tool.bat'
                
                new_path = os.path.join(restart_tools_dir, new_name)
                if old_path != new_path:
                    os.rename(old_path, new_path)
                    print(f"  重命名: {file} -> {new_name}")

if __name__ == "__main__":
    main()