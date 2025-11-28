#!/usr/bin/env python3

import json
import os

def reset_backend_data():
    """Reset the backend mock database to empty state"""
    print("🧹 Resetting backend mock database...")
    
    # Clear mock database
    users_db = {}
    tokens_db = {}
    
    # Save empty databases
    mock_db_data = {
        'users': users_db,
        'tokens': tokens_db
    }
    
    # Write to file
    with open('mock_db.json', 'w') as f:
        json.dump(mock_db_data, f, indent=2)
    
    print("✅ Backend mock database reset successfully!")
    print("📊 Database now contains:")
    print(f"   - Users: {len(users_db)}")
    print(f"   - Tokens: {len(tokens_db)}")

if __name__ == "__main__":
    reset_backend_data() 