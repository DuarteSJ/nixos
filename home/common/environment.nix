{config, ...}: {
  home.sessionVariables = {
    EDITOR = config.vars.editor;
  };
}
