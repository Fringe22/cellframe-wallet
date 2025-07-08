import subprocess
import os

def exampleRequest():
    try:
        #on Windows cli is located in C:\Program Files\cellframe-node\cellframe-node-cli.exe
        str_cmd_get = r'C:\Program Files\cellframe-node\cellframe-node-cli.exe help'

        # Use a list to handle spaces in the path properly
        cmd_list = [r'C:\Program Files\cellframe-node\cellframe-node-cli.exe', 'help']
        result = subprocess.run(cmd_list, capture_output=True, text=True)
        
        # Check if command was successful
        if result.returncode != 0:
            return [f"Command failed with return code: {result.returncode}", f"Error: {result.stderr}"]
        
        # Return the command output as a list of strings
        lines = result.stdout.split('\n')
        data = []
        
        for line in lines:  # Show all lines
            if line.strip():
                data.append(line.strip())
        
        # If no output, add a message
        if not data:
            data.append("Command executed successfully but returned no output")
            data.append(f"Command: {str_cmd_get}")
            data.append(f"Return code: {result.returncode}")
            data.append(f"Stdout length: {len(result.stdout)}")
            data.append(f"Stderr length: {len(result.stderr)}")
        
        return data
    except Exception as e:
        return [f"Error: {str(e)}", f"Command was: {str_cmd_get}"]

def getCommandHelp(command):
    """Get help for a specific command"""
    try:
        cmd_list = [r'C:\Program Files\cellframe-node\cellframe-node-cli.exe', command, 'help']
        result = subprocess.run(cmd_list, capture_output=True, text=True)
        
        if result.returncode != 0:
            return [f"Command '{command}' failed with return code: {result.returncode}", f"Error: {result.stderr}"]
        
        lines = result.stdout.split('\n')
        data = []
        
        for line in lines:  # Show all lines
            if line.strip():
                data.append(line.strip())
        
        return data
    except Exception as e:
        return [f"Error getting help for '{command}': {str(e)}"]

def getDagInfo():
    """Get DAG information"""
    try:
        cmd_list = [r'C:\Program Files\cellframe-node\cellframe-node-cli.exe', 'dag', 'info']
        result = subprocess.run(cmd_list, capture_output=True, text=True)
        
        if result.returncode != 0:
            return [f"DAG info failed with return code: {result.returncode}", f"Error: {result.stderr}"]
        
        lines = result.stdout.split('\n')
        data = []
        
        for line in lines:  # Show all lines
            if line.strip():
                data.append(line.strip())
        
        return data
    except Exception as e:
        return [f"Error getting DAG info: {str(e)}"]