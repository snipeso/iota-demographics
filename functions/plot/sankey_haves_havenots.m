function sankey_haves_havenots(Variable1, Variable2, Label1, Label2, PlotProps)


links={Label1, Label2, nnz(Variable1 & Variable2);
    ['no ' Label1], ['no ' Label2], nnz(~Variable1 & ~Variable2);
    ['no ' Label1], Label2, nnz(~Variable1 & Variable2);
    Label1, ['no ' Label2], nnz(Variable1 & ~Variable2);
    };

% 创建桑基图对象(Create a Sankey diagram object)
SK=SSankey(links(:,1),links(:,2),links(:,3));

% 修改链接颜色渲染方式(Set link color rendering method)
% 'left'/'right'/'interp'(default)/'map'/'simple'
SK.RenderingMethod='interp';  

% 修改对齐方式(Set alignment)
% 'up'/'down'/'center'(default)
SK.Align='center';

% 修改文本位置(Set text location)
% 'left'(default)/'right'/'top'/'center'/'bottom'
SK.LabelLocation='top';

SK.Sep=.2;

SK.ColorList(3, :) = chART.color_picker(1, '', 'red');
SK.ColorList(1, :) = chART.color_picker(1, '', 'yellow');
SK.ColorList([2, 4], :) = repmat([.5 .5 .5], 2, 1);

% 开始绘图(Start drawing)
SK.draw()
chART.set_axis_properties(PlotProps)