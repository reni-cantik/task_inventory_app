class Account {
  final String username;
  final String password;
  final String role;
  bool approved;

  Account({
    required this.username,
    required this.password,
    required this.role,
    this.approved = false,
  });
}

class TaskItem {
  String name;
  String category;
  String status;
  String description;

  TaskItem({
    required this.name,
    required this.category,
    required this.status,
    required this.description,
  });
}

class AccountStore {
  static final List<Account> accounts = [
    Account(
      username: 'admin1',
      password: 'password',
      role: 'Super Admin',
      approved: true,
    ),
    Account(
      username: 'user1',
      password: 'password',
      role: 'User',
      approved: true,
    ),
  ];

  static String? register(String username, String password, String role) {
    final cleanUsername = username.trim();

    if (cleanUsername.isEmpty || password.isEmpty) {
      return 'Username dan password wajib diisi.';
    }

    if (role != 'User' && role != 'Admin') {
      return 'Role tidak valid.';
    }

    final exists = accounts.any(
      (account) =>
          account.username.toLowerCase() == cleanUsername.toLowerCase(),
    );

    if (exists) {
      return 'Username sudah digunakan.';
    }

    accounts.add(
      Account(
        username: cleanUsername,
        password: password,
        role: role,
        approved: false,
      ),
    );

    return null;
  }

  static Account? login(String username, String password) {
    for (final account in accounts) {
      if (account.username.toLowerCase() == username.trim().toLowerCase() &&
          account.password == password) {
        return account;
      }
    }

    return null;
  }

  static List<Account> get pendingAccounts =>
      accounts.where((account) => !account.approved).toList();

  static void approveAccount(Account account) {
    if (account.role == 'Super Admin') return;
    account.approved = true;
  }
}

class ItemStore {
  static final List<TaskItem> items = [
    TaskItem(
      name: 'Membuat Website Sekolah',
      category: 'Tugas',
      status: 'Berjalan',
      description: 'Membuat website informasi SMK Negeri 1 Beringin.',
    ),
    TaskItem(
      name: 'Laptop ASUS',
      category: 'Inventory',
      status: 'Tersedia',
      description: 'Laptop untuk kegiatan pembelajaran pemrograman.',
    ),
    TaskItem(
      name: 'Membuat Database',
      category: 'Tugas',
      status: 'Selesai',
      description: 'Membuat database menggunakan MySQL.',
    ),
  ];
}
