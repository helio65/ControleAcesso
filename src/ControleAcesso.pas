unit ControleAcesso;

interface

uses
  System.Classes, System.SysUtils, Vcl.ActnList, Firedac.Comp.Client, Firedac.DApt;

type
  TControleAcesso = class
  private
    FSQL : TStringBuilder;
    FQuery : TFDQuery;
    procedure CreateAction(AComponent : TCustomActionList);
    procedure CreateCategory(AComponent : TCustomActionList);
  public
    constructor Create(AComponent : TCustomActionList; AConnection : TFDConnection);
    destructor Destroy; override;
  end;

implementation

constructor TControleAcesso.Create(AComponent: TCustomActionList; AConnection : TFDConnection);
begin
  FSQL              := TStringBuilder.Create;
  FQuery            := TFDQuery.Create(nil);
  FQuery.Connection := AConnection;
  Self.CreateCategory(AComponent);
  Self.CreateAction(AComponent);
end;

procedure TControleAcesso.CreateAction(AComponent: TCustomActionList);
var
  LIndex,
  LCoCategory : Integer;
begin
  for LIndex := 0 to Pred(AComponent.ActionCount) do
  begin

    if not FQuery.Connection.InTransaction then
      FQuery.Connection.StartTransaction;

    FSQL.Clear;
    FSQL.Append('select co_category from ca_category where nm_category = :nm_category;');

    FQuery.SQL.Clear;
    FQuery.SQL.Text := FSQL.ToString;
    FQuery.ParamByName('nm_category').AsString := AComponent.Actions[LIndex].Category;
    FQuery.Open();

    LCoCategory := FQuery.FieldByName('co_category').AsInteger;

    FSQL.Clear;
    FSQL.AppendLine('insert into ca_action (co_action, co_category, nm_action, tx_action_caption)     ')
        .AppendLine('values (gen_id(seq_co_action, 1), :co_category, :nm_action, :tx_action_caption); ');

    FQuery.Close;
    FQuery.SQL.Clear;
    FQuery.SQL.Text := FSQL.ToString;
    FQuery.ParamByName('co_category').AsInteger      := LCoCategory;
    FQuery.ParamByName('nm_action').AsString         := AComponent.Actions[LIndex].Name;
    FQuery.ParamByName('tx_action_caption').AsString := AComponent.Actions[LIndex].Caption;;
    try
      FQuery.ExecSQL;
      FQuery.Connection.Commit;
    except
      on e : exception do
      begin
        FQuery.Connection.Rollback;
        raise Exception.Create(e.Message);
      end;
    end;
  end;
end;

procedure TControleAcesso.CreateCategory(AComponent: TCustomActionList);
var
  LIndex : Integer;
  LListCategory : TStringList;
begin
  LListCategory            := TStringList.Create;
  LListCategory.Sorted     := True;
  LListCategory.Duplicates := dupIgnore;
  try
    for LIndex := 0 to Pred(AComponent.ActionCount) do
    begin
      LListCategory.Add(AComponent.Actions[LIndex].Category);
    end;
    for LIndex := 0 to LListCategory.Count - 1 do
    begin

      FSQL.Clear;
      FSQL.AppendLine('insert into ca_category (co_category, nm_category)                  ')
          .AppendLine('                 values (gen_id(seq_co_category, 1), :nm_category); ');

      if not FQuery.Connection.InTransaction then
        FQuery.Connection.StartTransaction;

      FQuery.SQL.Clear;
      FQuery.SQL.Text := FSQL.ToString;
      FQuery.ParamByName('nm_category').AsString := LListCategory[LIndex];
      try
        FQuery.ExecSQL;
        FQuery.Connection.Commit;
      except
        on e : exception do begin
          FQuery.Connection.Rollback;
          raise Exception.Create(e.Message);
        end;
      end;
    end;
  finally
    FreeAndNil(LListCategory);
  end;
end;

destructor TControleAcesso.Destroy;
begin
  FreeAndNil(FSQL);
  FreeAndNil(FQuery);
  inherited;
end;

end.
