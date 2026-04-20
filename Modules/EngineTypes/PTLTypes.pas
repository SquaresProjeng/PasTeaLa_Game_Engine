unit PTLTypes;

interface

const
    GL_CLAMP_TO_EDGE =$812F;
    GL_POLYGON_OFFSET_FILL  = $8037;

Type
//*--------------------- Базовые типы данных движка -------------------------*//
    PTL_UINT    =Cardinal;
    PTL_Int     =Integer;
    PTL_Float   =Single;
    PTL_Bool    =ByteBool;
    PTL_Double  =Double;
    PTL_Int64   =Int64;
    PTL_Ar_Int  =array of PTL_Int;
    PTL_Ar_List =array of PTL_UINT;
    PTL_Ar_Float=array of PTL_Float;
//*------------------------ Простные типы данных ----------------------------*//
    PTL_Point_2D = record x, y       :PTL_Float; end;
    PTL_Point_3D = record x, y, z    :PTL_Float; end;
    PTL_Point_4D = record x, y, z, w :PTL_Float; end;

    PTL_Point_2Di = record x, y       :PTL_Int; end;
    PTL_Point_3Di = record x, y, z    :PTL_Int; end;
    PTL_Point_4Di = record x, y, z, w :PTL_Int; end;

    PTL_Quaternion = PTL_Point_4D;
    PTL_Trlangle = array[0..2] of PTL_Point_3D;

    PTL_Vector_2D = array[0..1] of PTL_Float;
    PTL_Vector_3D = array[0..2] of PTL_Float;
    PTL_Vector_4D = array[0..3] of PTL_Float;
    PTL_Vector_2Di = array[0..1] of PTL_Int;
    PTL_Vector_3Di = array[0..2] of PTL_Int;
    PTL_Vector_4Di = array[0..3] of PTL_Int;

    PTL_Color_3D = record R, G, B   :PTL_Float; end;
    PTL_Color_4D = record R, G, B, A:PTL_Float; end;
//*----------------------- Матричные типы данных ----------------------------*//
    DPTL_Matrix_2 = ^PTL_Matrix_2;
    DPTL_Matrix_3 = ^PTL_Matrix_3;
    DPTL_Matrix_4 = ^PTL_Matrix_4;

    PTL_Matrix_2 = array[0..1, 0..1] of PTL_Float;
    PTL_Matrix_3 = array[0..2, 0..2] of PTL_Float;
    PTL_Matrix_4 = array[0..3, 0..3] of PTL_Float;
//*---------------------- Комплексные типы данных ---------------------------*//
    PTL_Material  = record Ambient, Diffuse, Specular:PTL_Vector_4D; Shininess:PTL_Float; end;
    PTL_Coords_2D = record Position, Rotation, Scale: PTL_Point_2D; end;
    PTL_Coords_3D = record Position, Rotation, Scale: PTL_Point_3D; end;

    PTL_Vertex = record
        Position    : PTL_Point_3D;
        TexCoords   : PTL_Point_2D;
        Normal      : PTL_Point_3D;
        Tangent     : PTL_Point_3D;
        Bitangent   : PTL_Point_3D;
    end;

    PTL_ARR_Vertex = array of PTL_Vertex;

    PTLModelData = record
        Vertices  : PTL_ARR_Vertex;  // Активные вершины для рендеринга
        OriginV   : PTL_ARR_Vertex;  // Оригинальные вершины для рендеринга
        Meshes    : PTL_Ar_List;
    end;

var
    WinWidth, WinHeight,  WinLeft,  WinTop:integer;


function  Set_Point(x,y,z,w:PTL_Float):PTL_Point_4D;  overload;
function  Set_Point(x,y,z:PTL_Float)  :PTL_Point_3D;  overload;
function  Set_Point(x,y:PTL_Float)    :PTL_Point_2D;  overload;

function  Set_Point(x,y,z,w:PTL_Int):PTL_Point_4Di;  overload;
function  Set_Point(x,y,z:PTL_Int)  :PTL_Point_3Di;  overload;
function  Set_Point(x,y:PTL_Int)    :PTL_Point_2Di;  overload;

procedure  Set_Point(var p:PTL_Point_4D;  a:PTL_Float);   overload;
procedure  Set_Point(var p:PTL_Point_3D;  a:PTL_Float);   overload;
procedure  Set_Point(var p:PTL_Point_2D;  a:PTL_Float);   overload;

function  Set_Vector(p:PTL_Point_3D): PTL_Vector_3D;

function  Set_Matrix(_00,_01,_02,_03,_10,_11,_12,_13,_20,_21,_22,_23,_30,_31,_32,_33:PTL_Float):PTL_Matrix_4; overload;
function  Set_Matrix(_00, _01, _02, _10, _11, _12, _20, _21, _22: PTL_Float):PTL_Matrix_3; overload;
function  Set_Matrix(_00, _01, _10, _11: PTL_Float):PTL_Matrix_2; overload;

function  Set_Color_RGBA(R,G,B,A:PTL_Float):PTL_Color_4d;
function  Set_Color_RGB(R,G,B:PTL_Float):PTL_Color_3d;

procedure Load_Win_Set(W,H,L,T:integer);

function Normalize(const V: PTL_Point_3D): PTL_Point_3D;
function Subtract(const V1, V2: PTL_Point_3D): PTL_Point_3D;
function Cross(const V1, V2: PTL_Point_3D): PTL_Point_3D; overload;
function Cross(const V1, V2: PTL_Point_2D): PTL_Float;    overload;
function Dot(const V1, V2: PTL_Point_3D): PTL_Float;

implementation

function Normalize(const V: PTL_Point_3D): PTL_Point_3D;
var Len: PTL_Float;
begin
    Len := Sqrt(V.X * V.X + V.Y * V.Y + V.Z * V.Z);
    Result.X := V.X / Len;
    Result.Y := V.Y / Len;
    Result.Z := V.Z / Len;
end;

function Subtract(const V1, V2: PTL_Point_3D): PTL_Point_3D;
begin
    Result.X := V1.X - V2.X;
    Result.Y := V1.Y - V2.Y;
    Result.Z := V1.Z - V2.Z;
end;

function Cross(const V1, V2: PTL_Point_3D): PTL_Point_3D;
begin
    Result.X := V1.Y * V2.Z - V1.Z * V2.Y;
    Result.Y := V1.Z * V2.X - V1.X * V2.Z;
    Result.Z := V1.X * V2.Y - V1.Y * V2.X;
end;

function Cross(const V1, V2: PTL_Point_2D): PTL_Float;
begin
    Result := V1.X * V2.Y - V1.Y * V2.X;
end;

function Dot(const V1, V2: PTL_Point_3D): PTL_Float;
begin
    Result := V1.X * V2.X + V1.Y * V2.Y + V1.Z * V2.Z;
end;

procedure Load_Win_Set(W,H,L,T:integer);
begin
    WinWidth:=W;
    WinHeight:=H;
    WinLeft:=L;
    WinTop:=T;
end;

function  Set_Vector(p:PTL_Point_3D): PTL_Vector_3D;
begin
    result[0]:=p.x;
    result[1]:=p.y;
    result[2]:=p.z;
end;

function  Set_Point(x,y,z,w:PTL_Float):PTL_Point_4D;
begin
    result.x:=x;
    result.y:=y;
    result.z:=z;
    result.w:=w;
end;

function  Set_Point(x,y,z:PTL_Float):PTL_Point_3D;
begin
    result.x:=x;
    result.y:=y;
    result.z:=z;
end;

function  Set_Point(x,y:PTL_Float):PTL_Point_2D;
begin
    result.x:=x;
    result.y:=y;
end;

function  Set_Point(x,y,z,w:PTL_Int):PTL_Point_4Di;
begin
    result.x:=x;
    result.y:=y;
    result.z:=z;
    result.w:=w;
end;

function  Set_Point(x,y,z:PTL_Int):PTL_Point_3Di;
begin
    result.x:=x;
    result.y:=y;
    result.z:=z;
end;

function  Set_Point(x,y:PTL_Int):PTL_Point_2Di;
begin
    result.x:=x;
    result.y:=y;
end;

procedure  Set_Point(var p:PTL_Point_4D;  a:PTL_Float);
begin
    p.x:=a;
    p.y:=a;
    p.z:=a;
    p.w:=a;
end;

procedure  Set_Point(var p:PTL_Point_3D;  a:PTL_Float);
begin
    p.x:=a;
    p.y:=a;
    p.z:=a;
end;

procedure  Set_Point(var p:PTL_Point_2D;  a:PTL_Float);
begin
    p.x:=a;
    p.y:=a;
end;
function  Set_Color_RGBA(R,G,B,A:PTL_Float):PTL_Color_4d;
begin
    result.R:=R;
    result.G:=G;
    result.B:=B;
    result.A:=A;
end;
function  Set_Color_RGB(R,G,B:PTL_Float):PTL_Color_3d;
begin
    result.R:=R;
    result.G:=G;
    result.B:=B;
end;

function  Set_Matrix(_00,_01,_02,_03,_10,_11,_12,_13,_20,_21,_22,_23,_30,_31,_32,_33:PTL_Float):PTL_Matrix_4; overload;
begin
    Result[0, 0] := _00;  Result[1, 0] := _10;  Result[2, 0] := _20;  Result[3, 0] := _30;
    Result[0, 1] := _01;  Result[1, 1] := _11;  Result[2, 1] := _21;  Result[3, 1] := _31;
    Result[0, 2] := _02;  Result[1, 2] := _12;  Result[2, 2] := _22;  Result[3, 2] := _32;
    Result[0, 3] := _03;  Result[1, 3] := _13;  Result[2, 3] := _23;  Result[3, 3] := _33;
end;

function  Set_Matrix(_00, _01, _02, _10, _11, _12, _20, _21, _22: PTL_Float):PTL_Matrix_3; overload;
begin
    Result[0, 0] := _00;  Result[1, 0] := _10;  Result[2, 0] := _20;
    Result[0, 1] := _01;  Result[1, 1] := _11;  Result[2, 1] := _21;
    Result[0, 2] := _02;  Result[1, 2] := _12;  Result[2, 2] := _22;
end;

function  Set_Matrix(_00, _01, _10, _11: PTL_Float):PTL_Matrix_2; overload;
begin
    Result[0, 0] := _00;  Result[1, 0] := _10;
    Result[0, 1] := _01;  Result[1, 1] := _11;
end;

end.
