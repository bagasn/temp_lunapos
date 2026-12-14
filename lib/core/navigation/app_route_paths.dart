enum AppRoutePaths {
  setting(path: '/app/setting', navigationPath: 'setting'),

  home(path: '/app', navigationPath: '/app'),

  loginPosInputPin(path: '/auth/pos-user/pin', navigationPath: 'pin'),
  loginPos(path: '/auth/pos-user', navigationPath: 'pos-user'),
  selectOutlet(path: '/auth/select-outlet', navigationPath: 'select-outlet'),
  forgotPassword(
    path: '/auth/forgot-password',
    navigationPath: 'forgot-password',
  ),
  register(path: '/auth/register', navigationPath: 'register'),
  login(path: '/auth', navigationPath: '/auth'),
  welcome(path: '/', navigationPath: '/');

  final String path;
  final String navigationPath;

  const AppRoutePaths({required this.path, required this.navigationPath});
}
